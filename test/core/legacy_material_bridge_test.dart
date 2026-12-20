// flutter_markdown_plus still builds with the SDK's Material: what it reads
// is the theme `legacyMaterialBridge` hands over. Remove with the bridge.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets('markdown widgets see the app theme, not the SDK default', (
    tester,
  ) async {
    late legacy.ThemeData seen;
    await pumpApp(
      tester,
      Builder(
        builder: (context) {
          seen = legacy.Theme.of(context);
          return const MarkdownBody(data: '# Title\n\n`code`');
        },
      ),
    );

    final app = Theme.of(tester.element(find.byType(MarkdownBody)));
    expect(seen.brightness, Brightness.dark);
    expect(seen.colorScheme.surface, app.colorScheme.surface);
    expect(seen.colorScheme.primary, app.colorScheme.primary);
    expect(seen.textTheme.bodyMedium, app.textTheme.bodyMedium);
  });
}
