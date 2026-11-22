import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:logging/logging.dart';
import 'package:window_manager/window_manager.dart';

import 'core/app_info.dart';
import 'core/logging.dart';
import 'core/theme.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/ui/app_shell.dart';

final _log = Logger('Main');

void main() async {
  initLogging();

  WidgetsFlutterBinding.ensureInitialized();

  // Bound the Flutter image cache so decoded base64 images from chat
  // history can't grow unbounded. Defaults are 1000 entries / 100 MB,
  // which is too generous for an LLM chat where tool results can return
  // dozens of screenshots in a single conversation.
  PaintingBinding.instance.imageCache
    ..maximumSize = 120
    ..maximumSizeBytes = 48 * 1024 * 1024;

  // Catch Flutter framework errors (widget build failures, etc.)
  FlutterError.onError = (details) {
    _log.severe(
      'FlutterError: ${details.exceptionAsString()}',
      details.exception,
      details.stack,
    );
  };

  // Catch async errors not handled by any zone.
  PlatformDispatcher.instance.onError = (error, stack) {
    _log.severe('Uncaught async error', error, stack);
    return true;
  };

  // AppInfo must be resolved before runApp: the User-Agent header, MCP
  // clientInfo and About section all read it synchronously. So are the
  // date formats of every locale (photo metadata tooltips), and the
  // stored settings: built on the defaults first, the panel's fields
  // would show them and the first model list be asked of the default
  // server.
  final container = ProviderContainer();
  await Future.wait([
    AppInfo.init(),
    windowManager.ensureInitialized(),
    initializeDateFormatting(),
    container.read(settingsProvider.notifier).loaded,
  ]);

  const windowOptions = WindowOptions(
    size: Size(1400, 900),
    minimumSize: Size(1024, 640),
    center: true,
    title: AppInfo.name,
    titleBarStyle: TitleBarStyle.normal,
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  runApp(
    UncontrolledProviderScope(container: container, child: const SpecterApp()),
  );
}

class SpecterApp extends StatelessWidget {
  const SpecterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: SpecterTheme.darkTheme,
      home: const AppShell(),
    );
  }
}
