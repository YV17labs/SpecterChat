import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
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
  await Future.wait<void>([
    AppInfo.init(),
    initializeDateFormatting(),
    container.read(settingsProvider.notifier).loaded,
  ]);

  // The runner's window exists before the first frame (hidden until then
  // on Windows, where nativeapi still finds it); set it up before it shows.
  final window = WindowManager.instance.getCurrent();
  if (window == null) {
    _log.warning('No native window found; keeping the runner defaults');
  } else {
    window
      ..title = AppInfo.name
      ..titleBarStyle = TitleBarStyle.normal
      ..minimumSize = const Size(1024, 640).toNative()
      ..setSize(const Size(1400, 900).toNative(), false)
      ..center()
      ..show()
      ..focus();
  }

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
      builder: legacyMaterialBridge,
      home: const AppShell(),
    );
  }
}
