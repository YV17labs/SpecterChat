import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:specterchat/core/theme.dart';
import 'package:specterchat/presentation/providers/conversation_export_provider.dart';
import 'package:specterchat/presentation/providers/database_provider.dart';
import 'package:specterchat/presentation/providers/image_providers.dart';
import 'package:specterchat/presentation/providers/link_provider.dart';
import 'package:specterchat/presentation/providers/llm_provider.dart';
import 'package:specterchat/presentation/providers/mcp_provider.dart';
import 'package:specterchat/presentation/providers/model_catalog_provider.dart';
import 'package:specterchat/presentation/providers/settings_provider.dart';

import 'fakes.dart';

/// Everything a widget test needs to run the real provider graph on top of
/// in-memory fakes.
class TestHarness {
  final conversations = InMemoryConversationRepository();
  final messages = InMemoryMessageRepository();
  final attachments = InMemoryAttachmentRepository();
  final settingsStore = InMemorySettingsStore();
  final modelCatalogStore = InMemoryModelCatalogStore();
  final mcp = FakeMcpService();
  final imageIo = FakeImageIo();
  final fileSaver = FakeFileSaver();
  final links = FakeLinkOpener();
  final annotationRenderer = FakeAnnotationRenderer();
  FakeLlmService llm;

  TestHarness({FakeLlmService? llm}) : llm = llm ?? FakeLlmService([]);

  List<Override> get overrides => [
    conversationRepositoryProvider.overrideWithValue(conversations),
    messageRepositoryProvider.overrideWithValue(messages),
    attachmentRepositoryProvider.overrideWithValue(attachments),
    settingsStoreProvider.overrideWithValue(settingsStore),
    modelCatalogStoreProvider.overrideWithValue(modelCatalogStore),
    mcpServiceProvider.overrideWithValue(mcp),
    llmServiceProvider.overrideWith((_) => llm),
    imageIoProvider.overrideWithValue(imageIo),
    fileSaverProvider.overrideWithValue(fileSaver),
    linkOpenerProvider.overrideWithValue(links),
    imageNormalizerProvider.overrideWithValue(
      const PassThroughImageNormalizer(),
    ),
    annotationRendererProvider.overrideWithValue(annotationRenderer),
  ];
}

/// Pumps [child] inside a themed [MaterialApp] and a [ProviderScope]
/// wired to [harness]. Returns the container for reads/writes.
///
/// As in the app (`main`), the stored settings are in before [child] is
/// built: the scope is pumped empty first, and kept.
Future<ProviderContainer> pumpApp(
  WidgetTester tester,
  Widget child, {
  TestHarness? harness,
  Size size = const Size(1400, 900),
}) async {
  final h = harness ?? TestHarness();
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  // One list for both pumps: the scope then keeps its container as is.
  final overrides = h.overrides;
  late ProviderContainer container;
  Widget scope(Widget home) => ProviderScope(
    overrides: overrides,
    child: Consumer(
      builder: (context, ref, _) {
        container = ProviderScope.containerOf(context);
        return home;
      },
    ),
  );
  await tester.pumpWidget(scope(const SizedBox()));
  await container.read(settingsProvider.notifier).loaded;
  await tester.pumpWidget(
    scope(
      MaterialApp(
        theme: SpecterTheme.darkTheme,
        builder: legacyMaterialBridge,
        home: Scaffold(body: child),
      ),
    ),
  );
  return container;
}
