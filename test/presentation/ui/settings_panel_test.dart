import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:specterchat/domain/models/app_settings.dart';
import 'package:specterchat/domain/models/context_length.dart';
import 'package:specterchat/domain/models/model_info.dart';
import 'package:specterchat/presentation/providers/conversation_provider.dart';
import 'package:specterchat/presentation/providers/settings_provider.dart';
import 'package:specterchat/presentation/ui/sidebar_right/settings_panel.dart';
import 'package:specterchat/presentation/ui/widgets/settings_fields.dart';

import '../../support/pump_app.dart';

/// The panel, on a surface tall enough for its whole (lazy) list.
Future<ProviderContainer> _pumpPanel(
  WidgetTester tester, {
  TestHarness? harness,
}) async {
  final container = await pumpApp(
    tester,
    const SizedBox(width: 320, child: SettingsPanel()),
    harness: harness,
    size: const Size(1400, 2400),
  );
  await tester.pumpAndSettle();
  return container;
}

/// A harness whose stored settings select `qwen`.
TestHarness _qwen() => TestHarness()
  ..settingsStore.stored = const AppSettings(
    api: ApiSettings(selectedModel: 'qwen'),
  );

/// The text field under [label].
Finder _fieldOf(String label) => find.descendant(
  of: find.widgetWithText(LabeledField, label),
  matching: find.byType(TextField),
);

void main() {
  testWidgets('global mode: edits write to app settings', (tester) async {
    final container = await _pumpPanel(tester);
    expect(find.text('Editing settings for this conversation'), findsNothing);

    await tester.enterText(_fieldOf('Base URL'), 'http://example.test/v1');
    expect(
      container.read(settingsProvider).api.baseUrl,
      'http://example.test/v1',
    );

    final prompt = find.widgetWithText(
      TextField,
      'You are a helpful assistant...',
    );
    await tester.scrollUntilVisible(
      prompt,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(prompt, 'Be terse');
    expect(container.read(settingsProvider).defaultSystemPrompt, 'Be terse');
  });

  testWidgets('conversation mode: edits go to the conversation override', (
    tester,
  ) async {
    final harness = TestHarness();
    final container = await _pumpPanel(tester, harness: harness);
    final id = await harness.conversations.createConversation();
    container.read(conversationControllerProvider.notifier).select(id);
    await tester.pumpAndSettle();
    expect(find.text('Editing settings for this conversation'), findsOneWidget);

    final prompt = find.widgetWithText(
      TextField,
      'You are a helpful assistant...',
    );
    await tester.scrollUntilVisible(
      prompt,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(prompt, 'Only for this chat');
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      harness.conversations.rows[id]!.settings!.systemPrompt,
      'Only for this chat',
    );
    expect(container.read(settingsProvider).defaultSystemPrompt, isEmpty);
  });

  testWidgets('stored settings fill the fields once loaded', (tester) async {
    final harness = TestHarness()
      ..settingsStore.stored = const AppSettings(
        defaultSystemPrompt: 'Stored prompt',
        generation: GenerationSettings(maxTokens: 2048),
        api: ApiSettings(imageHistoryLimit: 5),
      );
    await _pumpPanel(tester, harness: harness);
    expect(find.widgetWithText(TextField, 'Stored prompt'), findsOneWidget);
    expect(find.widgetWithText(TextField, '2048'), findsOneWidget);
    expect(find.widgetWithText(TextField, '5'), findsOneWidget);
  });

  testWidgets("a fresh install's first edit stays in its field", (
    tester,
  ) async {
    final container = await _pumpPanel(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'You are a helpful assistant...'),
      'Be terse',
    );
    await tester.pump();
    expect(container.read(settingsProvider).defaultSystemPrompt, 'Be terse');
    expect(find.widgetWithText(TextField, 'Be terse'), findsOneWidget);
  });

  testWidgets('Generation offers the OpenAI API sampling fields only', (
    tester,
  ) async {
    await _pumpPanel(tester);
    for (final label in ['Top-K', 'Min-P', 'Repeat Penalty']) {
      expect(find.text(label), findsNothing, reason: label);
    }
    expect(find.textContaining('set on the server'), findsOneWidget);
  });

  group('Reasoning', () {
    Finder field() => find.byType(DropdownButtonFormField<ReasoningEffort?>);

    Future<void> choose(WidgetTester tester, String label) async {
      await tester.scrollUntilVisible(
        field(),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(field());
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    testWidgets('the model default until a level is chosen', (tester) async {
      final container = await _pumpPanel(tester);
      expect(
        find.descendant(of: field(), matching: find.text('Model default')),
        findsOneWidget,
      );
      expect(find.textContaining('Not sent'), findsOneWidget);

      await choose(tester, 'Low');
      expect(
        container.read(settingsProvider).generation.reasoningEffort,
        ReasoningEffort.low,
      );
      expect(find.textContaining('Sent as reasoning_effort'), findsOneWidget);

      await choose(tester, 'Model default');
      expect(
        container.read(settingsProvider).generation.reasoningEffort,
        isNull,
      );
    });

    testWidgets('offers every level of the API, Off included', (tester) async {
      await _pumpPanel(tester);
      await tester.scrollUntilVisible(
        field(),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(field());
      await tester.pumpAndSettle();
      for (final label in [
        'Model default',
        'Off',
        'Minimal',
        'Low',
        'Medium',
        'High',
        'Extra high',
        'Max',
      ]) {
        expect(find.text(label), findsWidgets, reason: label);
      }
    });

    testWidgets('a conversation keeps its own level', (tester) async {
      final harness = TestHarness();
      final container = await _pumpPanel(tester, harness: harness);
      final id = await harness.conversations.createConversation();
      container.read(conversationControllerProvider.notifier).select(id);
      await tester.pumpAndSettle();

      await choose(tester, 'High');
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        harness.conversations.rows[id]!.settings!.generation!.reasoningEffort,
        ReasoningEffort.high,
      );
      expect(
        container.read(settingsProvider).generation.reasoningEffort,
        isNull,
      );
    });
  });

  group('Context Length', () {
    Finder field() => _fieldOf('Context Length');

    Future<ProviderContainer> pumpPanel(
      WidgetTester tester,
      ServerContextLength server,
    ) => _pumpPanel(tester, harness: _qwen()..llm.serverContextLength = server);

    testWidgets('the window the server reports, not editable', (tester) async {
      await pumpPanel(tester, (published: true, tokens: 65536));
      expect(find.text('65536 tokens, reported by the server'), findsOneWidget);
      expect(find.text("Change it in the server's settings."), findsOneWidget);
      expect(field(), findsNothing);
    });

    testWidgets('read once a server that publishes it has loaded the model', (
      tester,
    ) async {
      await pumpPanel(tester, (published: true, tokens: null));
      expect(
        find.text('Read from the server once it has loaded the model'),
        findsOneWidget,
      );
      expect(find.text('Until then, 32768 is assumed.'), findsOneWidget);
      expect(field(), findsNothing);
    });

    testWidgets('typed in when the server publishes none', (tester) async {
      final container = await pumpPanel(tester, (
        published: false,
        tokens: null,
      ));
      expect(
        find.text('Not reported by the server: enter the window it runs with.'),
        findsOneWidget,
      );
      await tester.enterText(field(), '8192');
      expect(container.read(settingsProvider).api.contextLength, 8192);
    });
  });

  group('Capabilities', () {
    Finder switchOf(String label) => find.descendant(
      of: find.widgetWithText(SwitchRow, label),
      matching: find.byType(Switch),
    );

    testWidgets('unknown: all offered until the user says otherwise', (
      tester,
    ) async {
      final harness = _qwen()..llm.models = const [ModelInfo(id: 'qwen')];
      final container = await _pumpPanel(tester, harness: harness);
      expect(
        find.text('Not reported by the server: say what the model does.'),
        findsOneWidget,
      );
      expect(find.text('Images Kept'), findsOneWidget);
      // The photos attached to a model with vision are saved too.
      expect(find.text('Photo Metadata'), findsOneWidget);
      expect(find.text('MCP Servers'), findsOneWidget);

      await tester.tap(switchOf('Reads images'));
      await tester.pumpAndSettle();
      expect(
        container.read(settingsProvider).api.modelTraits['qwen'],
        const ModelTraits(vision: false),
      );
      expect(find.text('Images Kept'), findsNothing);
      expect(find.text('About'), findsOneWidget); // the list is built down
      expect(find.text('Photo Metadata'), findsNothing);
      expect(find.text('MCP Servers'), findsOneWidget);

      await tester.tap(switchOf('Calls tools'));
      await tester.pumpAndSettle();
      expect(find.text('MCP Servers'), findsNothing);

      await tester.pump(const Duration(seconds: 1)); // debounced save
      expect(
        (await harness.settingsStore.load())?.api.modelTraits['qwen'],
        const ModelTraits(vision: false, tools: false),
      );
    });

    testWidgets('reported: shown as the server says, not editable', (
      tester,
    ) async {
      final harness = _qwen()
        ..llm.models = const [
          ModelInfo(
            id: 'qwen',
            traits: ModelTraits(vision: false, tools: true),
          ),
        ];
      await _pumpPanel(tester, harness: harness);
      expect(find.text('Reported by the server.'), findsOneWidget);
      expect(find.text('Images Kept'), findsNothing);
      expect(find.text('About'), findsOneWidget); // the list is built down
      expect(find.text('Photo Metadata'), findsNothing);
      expect(find.text('MCP Servers'), findsOneWidget);
      for (final label in ['Reads images', 'Calls tools']) {
        expect(tester.widget<Switch>(switchOf(label)).onChanged, isNull);
      }
    });
  });

  testWidgets('Images Kept reads "All" when every image travels', (
    tester,
  ) async {
    final container = await _pumpPanel(tester);
    final field = _fieldOf('Images Kept');
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.widgetWithText(TextField, 'All'), findsOneWidget);

    await tester.enterText(field, '3');
    expect(container.read(settingsProvider).api.imageHistoryLimit, 3);
    await tester.enterText(field, '');
    expect(container.read(settingsProvider).api.imageHistoryLimit, 0);
  });
}
