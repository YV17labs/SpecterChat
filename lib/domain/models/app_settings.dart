import 'package:freezed_annotation/freezed_annotation.dart';

import 'image_settings.dart';
import 'model_info.dart';

part 'app_settings.freezed.dart';
part 'app_settings.g.dart';

/// Where a fresh install looks for a server: Ollama on this machine, at
/// its OpenAI-compatible endpoint. Saved settings keep their own URL.
const kDefaultBaseUrl = 'http://localhost:11434/v1';

@freezed
abstract class ApiSettings with _$ApiSettings {
  const factory ApiSettings({
    @Default(kDefaultBaseUrl) String baseUrl,
    @Default('') String apiKey,
    @Default('') String selectedModel,
    @Default(32768) int contextLength,

    /// How many of a history's images are sent, the newest first. `0`
    /// sends every one of them, which is the default: keeping only the
    /// last few is what an agent watching a screen wants, not what a
    /// conversation about three photographs wants.
    @Default(0) int imageHistoryLimit,

    /// What the user says text models read and call, by model id — for
    /// what their server does not say (`EffectiveTraits`).
    @Default(<String, ModelTraits>{}) Map<String, ModelTraits> modelTraits,
  }) = _ApiSettings;

  factory ApiSettings.fromJson(Map<String, dynamic> json) =>
      _$ApiSettingsFromJson(json);
}

/// Sampling settings of a text request: the OpenAI API's fields only. The
/// defaults are what Qwen 3.8 recommends for thinking mode, Qwen being the
/// best model to run locally for now.
@freezed
abstract class GenerationSettings with _$GenerationSettings {
  const factory GenerationSettings({
    @Default(1.0) double temperature,
    @Default(0.95) double topP,
    @Default(4096) int maxTokens,
    @Default(0.0) double frequencyPenalty,
    @Default(0.0) double presencePenalty,
  }) = _GenerationSettings;

  factory GenerationSettings.fromJson(Map<String, dynamic> json) =>
      _$GenerationSettingsFromJson(json);
}

/// Persisted configuration of one MCP server. Runtime state (connection,
/// tool list, prompts…) lives in `McpServerState` and is never written to
/// disk — a connection does not survive an app restart.
///
/// Unknown keys in stored JSON (from older versions that persisted runtime
/// fields here) are ignored on load.
@freezed
abstract class McpServerConfig with _$McpServerConfig {
  const factory McpServerConfig({
    required String id,
    required String name,
    required String url,
    @Default(<String, String>{}) Map<String, String> headers,

    /// Global on/off switch. A disabled server is never connected
    /// automatically and never exposes tools, even if a conversation lists
    /// it in its `enabledMcpServerIds`.
    @Default(true) bool enabled,
  }) = _McpServerConfig;

  factory McpServerConfig.fromJson(Map<String, dynamic> json) =>
      _$McpServerConfigFromJson(json);
}

@freezed
abstract class McpToolInfo with _$McpToolInfo {
  const factory McpToolInfo({
    required String name,
    required String description,
    required Map<String, dynamic> inputSchema,
    @Default('') String title,
    @Default(true) bool enabled,
    McpToolAnnotations? annotations,
    @Default([]) List<McpIcon> icons,
  }) = _McpToolInfo;

  factory McpToolInfo.fromJson(Map<String, dynamic> json) =>
      _$McpToolInfoFromJson(json);
}

/// Tool annotation hints — non-authoritative behaviour signals.
///
/// All hints default to "most permissive" for safety: `readOnlyHint: false`
/// and `destructiveHint: true` mean we assume a tool may mutate or destroy
/// unless the server states otherwise.
@freezed
abstract class McpToolAnnotations with _$McpToolAnnotations {
  const factory McpToolAnnotations({
    String? title,
    @Default(false) bool readOnlyHint,
    @Default(true) bool destructiveHint,
    @Default(false) bool idempotentHint,
    @Default(true) bool openWorldHint,
  }) = _McpToolAnnotations;

  factory McpToolAnnotations.fromJson(Map<String, dynamic> json) =>
      _$McpToolAnnotationsFromJson(json);
}

/// Themed icon reference from an MCP server (server/tool/prompt/resource).
///
/// [src] is typically a `data:` URI or an HTTPS URL. [theme] is `light`
/// or `dark` when the server provides separate assets per appearance.
@freezed
abstract class McpIcon with _$McpIcon {
  const factory McpIcon({
    required String src,
    String? mimeType,
    @Default([]) List<String> sizes,
    String? theme,
  }) = _McpIcon;

  factory McpIcon.fromJson(Map<String, dynamic> json) =>
      _$McpIconFromJson(json);
}

@freezed
abstract class McpPromptArgument with _$McpPromptArgument {
  const factory McpPromptArgument({
    required String name,
    String? title,
    String? description,
    @Default(false) bool required,
  }) = _McpPromptArgument;

  factory McpPromptArgument.fromJson(Map<String, dynamic> json) =>
      _$McpPromptArgumentFromJson(json);
}

@freezed
abstract class McpPrompt with _$McpPrompt {
  const factory McpPrompt({
    required String name,
    String? title,
    String? description,
    @Default([]) List<McpPromptArgument> arguments,
    @Default([]) List<McpIcon> icons,
  }) = _McpPrompt;

  factory McpPrompt.fromJson(Map<String, dynamic> json) =>
      _$McpPromptFromJson(json);
}

@freezed
abstract class McpResource with _$McpResource {
  const factory McpResource({
    required String uri,
    required String name,
    String? title,
    String? description,
    String? mimeType,
    @Default([]) List<McpIcon> icons,
  }) = _McpResource;

  factory McpResource.fromJson(Map<String, dynamic> json) =>
      _$McpResourceFromJson(json);
}

@freezed
abstract class McpResourceTemplate with _$McpResourceTemplate {
  const factory McpResourceTemplate({
    required String uriTemplate,
    required String name,
    String? title,
    String? description,
    String? mimeType,
    @Default([]) List<McpIcon> icons,
  }) = _McpResourceTemplate;

  factory McpResourceTemplate.fromJson(Map<String, dynamic> json) =>
      _$McpResourceTemplateFromJson(json);
}

/// What "Save as…" writes into a picture: a photo the user attached or
/// annotated, or an image a model made from one. The user's
/// choice, global. Keys of earlier versions (`camera`, `captureDate`,
/// `location`, and `markAiEdited`, whose stored `false` was only the old
/// default) are ignored on load.
@freezed
abstract class PhotoMetadataExport with _$PhotoMetadataExport {
  const factory PhotoMetadataExport({
    /// Give the saved image all the metadata of the original photo
    /// (`PhotoMetadata`), whatever it is.
    @Default(true) bool keepOriginal,

    /// Declare generated images as made by AI (IPTC digital source type).
    /// On unless the user turns it off.
    @Default(true) bool markGeneratedAsAi,
  }) = _PhotoMetadataExport;

  factory PhotoMetadataExport.fromJson(Map<String, dynamic> json) =>
      _$PhotoMetadataExportFromJson(json);
}

@freezed
abstract class AppSettings with _$AppSettings {
  const factory AppSettings({
    @Default(ApiSettings()) ApiSettings api,
    @Default(GenerationSettings()) GenerationSettings generation,

    /// Global defaults for image models; a conversation may override them.
    @Default(ImageSettings()) ImageSettings image,
    @Default(PhotoMetadataExport()) PhotoMetadataExport photoMetadata,
    @Default('') String defaultSystemPrompt,
    @Default([]) List<McpServerConfig> mcpServers,
  }) = _AppSettings;

  factory AppSettings.fromJson(Map<String, dynamic> json) =>
      _$AppSettingsFromJson(json);
}
