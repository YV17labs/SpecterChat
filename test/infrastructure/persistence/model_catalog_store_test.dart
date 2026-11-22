import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:specterchat/domain/models/model_info.dart';
import 'package:specterchat/infrastructure/persistence/shared_preferences_model_catalog_store.dart';

void main() {
  const store = SharedPreferencesModelCatalogStore();
  const info = ImageModelInfo(
    backend: 'torch',
    device: 'mps',
    capabilities: ImageCapabilities(
      referenceEdit: true,
      rgba: true,
      fixedSteps: 8,
    ),
    defaults: ImageDefaults(steps: 30),
    recommended: ImageRecommendations(steps: 8, baseSize: 2048),
  );

  test('empty when nothing was saved', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await store.load(), isEmpty);
  });

  test('round-trips the map under its own key', () async {
    SharedPreferences.setMockInitialValues({});
    await store.save(const {'qwen-image-2.1': info});
    expect(await store.load(), {'qwen-image-2.1': info});
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'model_catalog.image_models'});
    expect(prefs.containsKey('app_settings'), isFalse);
  });

  test('keeps how a model is asked; older entries were Pictor', () async {
    SharedPreferences.setMockInitialValues({});
    const mlx = ImageModelInfo(api: ImageApi.imagesEndpoint);
    await store.save(const {'mlx': mlx});
    expect(await store.load(), {'mlx': mlx});

    SharedPreferences.setMockInitialValues({
      'model_catalog.image_models':
          '{"old": {"backend": "torch"}, "next": {"api": "videoEndpoint"}}',
    });
    final loaded = await store.load();
    expect(loaded['old']!.api, ImageApi.chatGeneration);
    expect(loaded['next']!.api, ImageApi.chatGeneration);
  });

  test('what text models read and call round-trips on its own key', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await store.loadTraits(), isEmpty);
    const traits = {
      'qwen3-vl': ModelTraits(vision: true, tools: true),
      'gemma': ModelTraits(vision: true, tools: false),
    };
    await store.saveTraits(traits);
    expect(await store.loadTraits(), traits);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'model_catalog.traits'});
  });

  test('the windows servers reported round-trip under their own key', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await store.loadContextLengths(), isEmpty);
    const lengths = {
      'http://localhost:11434/v1': {'qwen3.8:27b': 32768, 'gemma4:12b': 8192},
    };
    await store.saveContextLengths(lengths);
    expect(await store.loadContextLengths(), lengths);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'model_catalog.context_lengths'});
  });

  test('mis-shaped windows are ignored', () async {
    SharedPreferences.setMockInitialValues({
      'model_catalog.context_lengths': '{"http://x/v1": 42}',
    });
    expect(await store.loadContextLengths(), isEmpty);
  });

  test('corrupted or mis-shaped JSON is ignored', () async {
    SharedPreferences.setMockInitialValues({
      'model_catalog.image_models': '{not json',
    });
    expect(await store.load(), isEmpty);
    SharedPreferences.setMockInitialValues({
      'model_catalog.image_models': '{"x": 42}',
    });
    expect(await store.load(), isEmpty);
  });
}
