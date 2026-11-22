import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:specterchat/domain/models/app_settings.dart';
import 'package:specterchat/domain/models/image_settings.dart';
import 'package:specterchat/domain/models/model_info.dart';
import 'package:specterchat/domain/models/request_profile.dart';
import 'package:specterchat/presentation/providers/llm_provider.dart';
import 'package:specterchat/presentation/providers/model_catalog_provider.dart';
import 'package:specterchat/presentation/providers/settings_provider.dart';

import '../../support/async.dart';
import '../../support/fakes.dart';

void main() {
  late ProviderContainer container;
  late InMemoryModelCatalogStore catalog;
  late FakeLlmService llm;

  setUp(() {
    catalog = InMemoryModelCatalogStore();
    llm = FakeLlmService([]);
    container = ProviderContainer(
      overrides: [
        settingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        modelCatalogStoreProvider.overrideWithValue(catalog),
        llmServiceProvider.overrideWith((_) => llm),
      ],
    );
    addTearDown(container.dispose);
  });

  test('a text model yields the effective sampling parameters', () async {
    container
        .read(settingsProvider.notifier)
        .updateGeneration(const GenerationSettings(temperature: 0.2));
    final profile = container.read(requestProfileProvider);
    expect(profile, isA<TextRequestProfile>());
    expect((profile as TextRequestProfile).generation.temperature, 0.2);
  });

  test('the budget is made against the window the server reports', () async {
    llm.serverContextLength = (published: true, tokens: 65536);
    container
        .read(settingsProvider.notifier)
        .updateApi(
          const ApiSettings(selectedModel: 'qwen', contextLength: 8192),
        );
    container.read(modelCatalogProvider);
    await pumpEventQueue(times: 4);
    expect(container.read(contextBudgetProvider).contextLength, 65536);
  });

  test('the budget sends every image, the last few, or none', () async {
    final settings = container.read(settingsProvider.notifier);
    settings.updateApi(const ApiSettings(selectedModel: 'qwen'));
    expect(container.read(contextBudgetProvider).imageLimit, isNull);

    settings.updateApi(
      const ApiSettings(selectedModel: 'qwen', imageHistoryLimit: 3),
    );
    expect(container.read(contextBudgetProvider).imageLimit, 3);

    // A model without vision is sent none, whatever is kept.
    settings.declareModelTraits('qwen', const ModelTraits(vision: false));
    expect(container.read(contextBudgetProvider).imageLimit, 0);
  });

  test('an image model yields the effective image options', () async {
    catalog.stored = const {'img': ImageModelInfo()};
    container.read(modelCatalogProvider);
    await settle();
    await settle();
    container
        .read(settingsProvider.notifier)
        .updateApi(const ApiSettings(selectedModel: 'img'));
    container
        .read(settingsProvider.notifier)
        .updateImage(const ImageSettings(steps: 4));
    final profile = container.read(requestProfileProvider);
    expect(profile, isA<ImageRequestProfile>());
    expect((profile as ImageRequestProfile).image.steps, 4);
    expect(profile.api, ImageApi.chatGeneration);
  });

  test('a model with a fixed schedule is not sent steps', () async {
    catalog.stored = const {
      'turbo': ImageModelInfo(capabilities: ImageCapabilities(fixedSteps: 8)),
    };
    container.read(modelCatalogProvider);
    await settle();
    await settle();
    container
        .read(settingsProvider.notifier)
        .updateApi(const ApiSettings(selectedModel: 'turbo'));
    container
        .read(settingsProvider.notifier)
        .updateImage(const ImageSettings(steps: 20, seed: 3));
    final profile = container.read(requestProfileProvider);
    expect(
      (profile as ImageRequestProfile).image,
      const ImageSettings(seed: 3),
    );
    // The setting is kept for the next model.
    expect(container.read(settingsProvider).image.steps, 20);
  });

  test('the profile says how the selected image model is asked', () async {
    catalog.stored = const {
      'mlx': ImageModelInfo(api: ImageApi.imagesEndpoint),
    };
    container.read(modelCatalogProvider);
    await settle();
    await settle();
    container
        .read(settingsProvider.notifier)
        .updateApi(const ApiSettings(selectedModel: 'mlx'));
    final profile = container.read(requestProfileProvider);
    expect((profile as ImageRequestProfile).api, ImageApi.imagesEndpoint);
  });
}
