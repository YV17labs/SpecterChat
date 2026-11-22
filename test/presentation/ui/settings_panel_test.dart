import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:specterchat/domain/models/app_settings.dart';
import 'package:specterchat/domain/models/context_length.dart';
import 'package:specterchat/presentation/providers/conversation_provider.dart';
import 'package:specterchat/presentation/providers/settings_provider.dart';
import 'package:specterchat/presentation/ui/sidebar_right/settings_panel.dart';
import 'package:specterchat/presentation/ui/widgets/settings_fields.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('global mode: edits write to app settings', (tester) async {
    final harness = TestHarness();
    final container = await pumpApp(
      tester,
      const SizedBox(width: 320, child: SettingsPanel()),
      harness: harness,
    );
    await tester.pumpAndSettle();
    expect(find.text('Editing settings for this conversation'), findsNothing);

    await tester.enterText(
      find.descendant(
        of: find.widgetWithText(LabeledField, 'Base URL'),
        matching: find.byType(TextField),
      ),
      'http://example.test/v1',
    );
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
    final container = await pumpApp(
      tester,
      const SizedBox(width: 320, child: SettingsPanel()),
      harness: harness,
    );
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

  testWidgets('photo metadata: both on by default, global', (tester) async {
    final harness = TestHarness();
    final container = await pumpApp(
      tester,
      const SizedBox(width: 320, child: SettingsPanel()),
      harness: harness,
    );
    final id = await harness.conversations.createConversation();
    container.read(conversationControllerProvider.notifier).select(id);
    await tester.pumpAndSettle();

    Finder switchOf(String label) => find.descendant(
      of: find.widgetWithText(SwitchRow, label),
      matching: find.byType(Switch),
    );
    await tester.scrollUntilVisible(
      switchOf('Mark generated images as AI'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(switchOf('Keep the original metadata'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Switch>(switchOf('Keep the original metadata')).value,
      isTrue,
    );
    expect(
      tester.widget<Switch>(switchOf('Mark generated images as AI')).value,
      isTrue,
    );

    await tester.tap(switchOf('Keep the original metadata'));
    await tester.pump();
    // Global even with a conversation selected: no override is involved.
    expect(
      container.read(settingsProvider).photoMetadata,
      const PhotoMetadataExport(keepOriginal: false),
    );
    await tester.pump(const Duration(seconds: 1)); // debounced save
    expect(
      (await harness.settingsStore.load())?.photoMetadata.keepOriginal,
      isFalse,
    );
  });

  testWidgets('Generation offers the OpenAI API sampling fields only', (
    tester,
  ) async {
    await pumpApp(tester, const SizedBox(width: 320, child: SettingsPanel()));
    await tester.pumpAndSettle();
    for (final label in ['Top-K', 'Min-P', 'Repeat Penalty']) {
      expect(find.text(label), findsNothing, reason: label);
    }
    expect(find.textContaining('set on the server'), findsOneWidget);
  });

  group('Context Length', () {
    Finder field() => find.descendant(
      of: find.widgetWithText(LabeledField, 'Context Length'),
      matching: find.byType(TextField),
    );

    Future<ProviderContainer> pumpPanel(
      WidgetTester tester,
      ServerContextLength server,
    ) async {
      final harness = TestHarness()
        ..settingsStore.stored = const AppSettings(
          api: ApiSettings(selectedModel: 'qwen'),
        )
        ..llm.serverContextLength = server;
      final container = await pumpApp(
        tester,
        const SizedBox(width: 320, child: SettingsPanel()),
        harness: harness,
      );
      await tester.pumpAndSettle();
      return container;
    }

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
}
