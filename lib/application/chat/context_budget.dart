import 'dart:convert';

import '../../domain/models/message.dart';
import '../../domain/models/message_stats.dart';
import '../../domain/models/request_context.dart';
import '../conversations/conversation_runs.dart';

/// Tokens counted for a picture of [width] × [height] pixels before it is
/// sent: one per 32 × 32 square. That is how Qwen's vision encoder sees a
/// picture (16-pixel patches merged two by two) — measured on qwen3.8
/// through Ollama, a 2048 × 1370 picture took 2759 tokens, its 64 × 43
/// squares and their framing — and a middle for the models that cut one
/// otherwise (tiles for OpenAI, pixels over 750 for Anthropic). What a
/// request really took, the server says after it (`usage`).
int imageTokens({required int width, required int height}) =>
    ((width + 31) ~/ 32) * ((height + 31) ~/ 32);

/// Tokens counted for a picture whose size was not recorded (written by
/// an earlier build), a guess: a 3:2 photo at the 2048-pixel cap of
/// attached pictures. A square one costs 4096, and a tool's or a model's
/// picture is not capped.
const int kUnsizedImageTokens = 64 * 43;

/// Bytes of UTF-8 per token. Four is the usual rule of thumb for prose;
/// JSON and code run denser, which is part of what [kBudgetBuffer] is
/// there to absorb.
const int kBytesPerToken = 4;

/// What a message costs beyond its content: its role, and the framing
/// the server's chat template puts around it.
const int kMessageTokens = 4;

/// The share of the window held back for the estimate being wrong, on
/// top of what the answer will take. Roo-Code holds back the same tenth
/// (`TOKEN_BUFFER_PERCENTAGE` in its context management).
const double kBudgetBuffer = 0.1;

/// What one request may carry, and so what is left out of it when the
/// history no longer fits.
///
/// The app talks to any OpenAI-compatible server: there is no tokenizer
/// to ask and no `count_tokens` endpoint to call, so what a history
/// weighs is estimated rather than measured and the buffer absorbs the
/// error. Trimming here rather than letting the server do it is the
/// whole point — a server that overflows decides alone what to forget,
/// says nothing about it, and can cut a tool call away from the result
/// that answers it.
class ContextBudget {
  /// The window the server runs the model with (`ContextLength`). Zero or
  /// less: nothing is trimmed.
  final int contextLength;

  /// What the answer may take, and so what the prompt may not
  /// (`GenerationSettings.maxTokens`).
  final int answerTokens;

  /// How many of the history's images travel, the newest first. `null`
  /// sends every one of them, and that is the default: keeping only the
  /// last few is not a norm — the one documented precedent is
  /// Anthropic's computer-use demo, which keeps three on the stated
  /// assumption that "images are screenshots that are of diminishing
  /// value as the conversation progresses". That assumption holds for an
  /// agent watching a screen and not for a conversation about three
  /// photographs, so the user says which they are having. `0` sends
  /// none: what a model without vision gets.
  final int? imageLimit;

  const ContextBudget({
    required this.contextLength,
    required this.answerTokens,
    this.imageLimit,
  });

  /// The whole history travels, whatever it weighs. What an image
  /// request uses — it carries no history worth trimming — and what a
  /// test uses when the budget is not what it is about.
  const ContextBudget.unlimited()
    : contextLength = 0,
      answerTokens = 0,
      imageLimit = null;

  /// This budget against [tokens], the window the server said.
  ContextBudget withContextLength(int tokens) => ContextBudget(
    contextLength: tokens,
    answerTokens: answerTokens,
    imageLimit: imageLimit,
  );

  /// What the prompt may weigh: the window, less the answer, less the
  /// buffer. `null` when no window was set, so nothing is weighed.
  int? get maxPromptTokens {
    if (contextLength <= 0) return null;
    final left =
        contextLength - answerTokens - (contextLength * kBudgetBuffer).round();
    return left > 0 ? left : 0;
  }
}

/// A history as it will be sent, and what it cost to make it fit.
typedef HistoryTrim = ({
  /// What goes to the model.
  List<Message> history,

  /// Whole exchanges dropped from the oldest end.
  int droppedRuns,

  /// Images taken off the messages that stayed.
  int droppedImages,

  /// What the request is estimated to weigh: the prelude and the history
  /// kept, not the margin — the next request learns what this estimate
  /// missed, not what the last correction did.
  int estimatedPromptTokens,
});

/// What goes out ahead of the history, estimated like it: the system
/// prompt, and each tool's name, description and schema. The envelope a
/// request puts them in is the codec's, and part of what
/// [missedByEstimate] learns. `0` for no [context] (an image request).
int estimatePreludeTokens(RequestContext? context) {
  if (context == null) return 0;
  var bytes = utf8Length(context.systemPrompt);
  for (final tool in context.tools) {
    bytes +=
        utf8Length(tool.name) +
        utf8Length(tool.description) +
        utf8Length(jsonEncode(tool.inputSchema));
  }
  return (context.systemPrompt.isEmpty ? 0 : kMessageTokens) + _tokensOf(bytes);
}

/// What the estimate missed on the last request [model] answered at
/// [endpoint]: what the server counted ([GenerationStats.promptTokens])
/// less what the app had estimated ([GenerationStats
/// .estimatedPromptTokens]) — the chat template, the tokenizer's ways. A
/// turn the server counted below the estimate is passed over (an
/// estimate too high, or a server that dropped what overflowed its
/// window) and an earlier one asked; `0` when none says.
int missedByEstimate(
  List<Message> history, {
  required String model,
  required String endpoint,
}) {
  for (final message in history.reversed) {
    if (message.stats
        case GenerationStats(
          model: final answeredBy,
          endpoint: final at,
          :final promptTokens?,
          :final estimatedPromptTokens?,
        )
        when answeredBy == model &&
            at == endpoint &&
            promptTokens >= estimatedPromptTokens) {
      return promptTokens - estimatedPromptTokens;
    }
  }
  return 0;
}

/// What [message] is estimated to weigh on the wire.
///
/// Only what is actually sent is counted. Reasoning never travels —
/// `OpenAiCodec.contentParts` drops thinking blocks — so counting it
/// would trim a history that fits. A tool result is counted as the text
/// the model is given, not as the whole server answer kept beside it.
int estimateMessageTokens(Message message) {
  final (:bytes, :pictures) = _countBlocks(message.content);
  return kMessageTokens + _tokensOf(bytes) + pictures;
}

/// Tokens for [bytes] of UTF-8, rounded up.
int _tokensOf(int bytes) => (bytes + kBytesPerToken - 1) ~/ kBytesPerToken;

/// What [blocks] send: the bytes of their text, and the tokens of their
/// pictures.
({int bytes, int pictures}) _countBlocks(Iterable<ContentBlock> blocks) {
  var bytes = 0;
  var pictures = 0;
  for (final block in blocks) {
    switch (block) {
      case TextContentBlock(:final text):
        bytes += utf8Length(text);
      case ToolCallContentBlock(:final name, :final arguments):
        bytes += utf8Length(name) + utf8Length(arguments);
      case ToolResultContentBlock(:final resultContent):
        final inner = _countBlocks(resultContent);
        bytes += inner.bytes;
        pictures += inner.pictures;
      case ImageContentBlock(:final width?, :final height?):
        pictures += imageTokens(width: width, height: height);
      case ImageContentBlock():
        pictures += kUnsizedImageTokens;
      case ThinkingContentBlock():
        break;
    }
  }
  return (bytes: bytes, pictures: pictures);
}

/// [history] cut down to what [budget] allows, the [prelude] going out
/// ahead of it and the [margin] — what the estimate missed last time — on
/// top.
///
/// Images go first, because one is worth thousands of tokens of the
/// conversation that would otherwise be dropped to make room for it.
/// What still does not fit is dropped a whole run at a time, oldest
/// first (see [runStartsOf]): anything finer can separate a tool call
/// from the result answering it, which the server then refuses. The last
/// run always stays — it holds the message being answered — even when it
/// alone is over budget, since sending it is the only way to find out
/// what the server makes of it.
HistoryTrim trimHistory(
  List<Message> history,
  ContextBudget budget, {
  int prelude = 0,
  int margin = 0,
}) {
  final limited = switch (budget.imageLimit) {
    null => (history: history, dropped: 0),
    final limit => _limitImages(history, limit),
  };

  var kept = limited.history;
  // Each message weighed once; dropping a run subtracts what it cost.
  final costs = [for (final message in kept) estimateMessageTokens(message)];
  var tokens = costs.fold(0, (total, cost) => total + cost);
  var droppedRuns = 0;
  final max = budget.maxPromptTokens;
  final besides = prelude + margin;

  if (max != null && tokens + besides > max) {
    final starts = runStartsOf(kept);
    var run = 0;
    var from = 0;
    while (tokens + besides > max && run + 1 < starts.length) {
      final end = starts[run + 1];
      for (var i = from; i < end; i++) {
        tokens -= costs[i];
      }
      from = end;
      run++;
      droppedRuns++;
    }
    if (from > 0) kept = kept.sublist(from);
  }

  return (
    history: kept,
    droppedRuns: droppedRuns,
    droppedImages: limited.dropped,
    estimatedPromptTokens: prelude + tokens,
  );
}

/// [history] with every image but the newest [limit] taken off the
/// messages that carry them, walking from the end so the pictures that
/// stay are the ones the model has just been shown.
({List<Message> history, int dropped}) _limitImages(
  List<Message> history,
  int limit,
) {
  var room = limit;
  var dropped = 0;
  List<Message>? out;

  for (var i = history.length - 1; i >= 0; i--) {
    final message = history[i];
    if (!message.hasImages) continue;

    // Removals only ever happen at or after the index being read, so the
    // copy stays aligned with the original for everything still to come.
    List<ContentBlock>? content;

    for (var j = message.content.length - 1; j >= 0; j--) {
      final block = message.content[j];
      if (block is ImageContentBlock) {
        if (room > 0) {
          room--;
        } else {
          (content ??= List<ContentBlock>.of(message.content)).removeAt(j);
          dropped++;
        }
      } else if (block is ToolResultContentBlock) {
        List<ContentBlock>? inner;
        for (var k = block.resultContent.length - 1; k >= 0; k--) {
          if (block.resultContent[k] is! ImageContentBlock) continue;
          if (room > 0) {
            room--;
          } else {
            (inner ??= List<ContentBlock>.of(block.resultContent)).removeAt(k);
            dropped++;
          }
        }
        if (inner != null) {
          (content ??= List<ContentBlock>.of(message.content))[j] = block
              .copyWith(resultContent: inner);
        }
      }
    }

    if (content != null) {
      (out ??= List<Message>.of(history))[i] = message.copyWith(
        content: content,
      );
    }
  }

  return (history: out ?? history, dropped: dropped);
}
