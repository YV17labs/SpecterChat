import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:specterchat/domain/models/app_settings.dart';
import 'package:specterchat/domain/models/model_info.dart';
import 'package:specterchat/domain/services/i_llm_service.dart';
import 'package:specterchat/presentation/providers/llm_provider.dart';
import 'package:specterchat/presentation/providers/model_catalog_provider.dart';
import 'package:specterchat/presentation/providers/settings_provider.dart';

import '../../support/async.dart';
import '../../support/fakes.dart';

const _image = ImageModelInfo(backend: 'torch');
const _imageModel = ModelInfo(id: 'img', image: _image);
const _textModel = ModelInfo(id: 'txt');

void main() {
  late FakeLlmService llm;
  late InMemoryModelCatalogStore store;
  late InMemorySettingsStore settingsStore;
  late ProviderContainer container;

  setUp(() {
    llm = FakeLlmService([]);
    store = InMemoryModelCatalogStore();
    settingsStore = InMemorySettingsStore();
    container = ProviderContainer(
      overrides: [
        llmServiceProvider.overrideWith((_) => llm),
        modelCatalogStoreProvider.overrideWithValue(store),
        settingsStoreProvider.overrideWithValue(settingsStore),
      ],
    );
    addTearDown(container.dispose);
  });

  test('starts loading, fetches once, remembers image models', () async {
    llm.models = const [_imageModel, _textModel];
    final first = container.read(modelCatalogProvider);
    expect(first.models, isA<AsyncLoading<List<ModelInfo>>>());
    expect(first.imageModels, isEmpty);

    await settle();
    await settle();
    final loaded = container.read(modelCatalogProvider);
    expect(loaded.models.value, [_imageModel, _textModel]);
    expect(loaded.imageModels, {'img': _image});
    expect(store.stored, {'img': _image});
    expect(store.saves, 1);
    expect(llm.fetchModelsCalls, 1);
  });

  test('the persisted cache is available before the fetch completes', () async {
    store.stored = const {'img': _image};
    llm.fetchModelsError = LlmException('down');
    container.read(modelCatalogProvider);
    await settle();
    await settle();
    final state = container.read(modelCatalogProvider);
    expect(state.models, isA<AsyncError<List<ModelInfo>>>());
    expect(state.imageModels, {'img': _image});
    expect(store.saves, 0, reason: 'nothing changed, nothing written');
  });

  test('selectedImageModelProvider follows the selection', () async {
    store.stored = const {'img': _image};
    container.read(modelCatalogProvider);
    await settle();
    await settle();
    expect(container.read(selectedImageModelProvider), isNull);
    container
        .read(settingsProvider.notifier)
        .updateApi(const ApiSettings(selectedModel: 'img'));
    expect(container.read(selectedImageModelProvider), _image);
  });

  test('a text model with a cached description is forgotten', () async {
    store.stored = const {'img': _image, 'other': _image};
    llm.models = const [ModelInfo(id: 'img')];
    container.read(modelCatalogProvider);
    await settle();
    await settle();
    expect(container.read(modelCatalogProvider).imageModels, {'other': _image});
    expect(store.stored, {'other': _image});
  });

  test(
    'a connection change refreshes (debounced); a model change does not',
    () async {
      container.read(modelCatalogProvider);
      await settle();
      await settle();
      expect(llm.fetchModelsCalls, 1);

      container
          .read(settingsProvider.notifier)
          .updateApi(const ApiSettings(selectedModel: 'img'));
      await settle();
      await settle();
      expect(llm.fetchModelsCalls, 1);

      // Typed keystroke by keystroke: one fetch once the user pauses.
      for (final url in ['http://o', 'http://ot', 'http://other/v1']) {
        container
            .read(settingsProvider.notifier)
            .updateApi(ApiSettings(baseUrl: url));
      }
      await settle();
      expect(llm.fetchModelsCalls, 1);
      await Future<void>.delayed(
        ModelCatalogNotifier.connectionDebounce +
            const Duration(milliseconds: 50),
      );
      expect(llm.fetchModelsCalls, 2);
    },
  );

  group('what the selected model reads and calls', () {
    Future<void> select(String model) async {
      container
          .read(settingsProvider.notifier)
          .updateApi(ApiSettings(selectedModel: model));
      container.read(modelCatalogProvider);
      await settle();
      await settle();
    }

    test("the server's list says it, the user's word does not count", () async {
      llm.models = const [
        ModelInfo(id: 'vl', traits: ModelTraits(vision: true, tools: false)),
      ];
      await select('vl');
      container
          .read(settingsProvider.notifier)
          .declareModelTraits(
            'vl',
            const ModelTraits(vision: false, tools: true),
          );
      final traits = container.read(selectedModelTraitsProvider);
      expect(traits.reported, const ModelTraits(vision: true, tools: false));
      expect((traits.vision, traits.tools), (true, false));
      expect(container.read(acceptsImagesProvider), isTrue);
    });

    test('a server that says nothing leaves it to the user', () async {
      llm.models = const [_textModel];
      await select('txt');
      expect(container.read(selectedModelTraitsProvider).vision, isTrue);
      expect(container.read(acceptsImagesProvider), isTrue);

      container
          .read(settingsProvider.notifier)
          .declareModelTraits('txt', const ModelTraits(vision: false));
      expect(container.read(selectedModelTraitsProvider).vision, isFalse);
      expect(container.read(acceptsImagesProvider), isFalse);
    });

    test(
      'what the server said is kept, through a refresh that fails',
      () async {
        const said = ModelTraits(vision: false, tools: false);
        llm.models = const [ModelInfo(id: 'vl', traits: said)];
        await select('vl');
        expect(store.storedTraits, {'vl': said});

        llm.fetchModelsError = LlmException('down');
        await container.read(modelCatalogProvider.notifier).refresh();
        expect(container.read(selectedModelTraitsProvider).reported, said);
        expect(container.read(acceptsImagesProvider), isFalse);
      },
    );

    test('and at the next launch, before the server is asked', () async {
      const said = ModelTraits(vision: false, tools: true);
      store.storedTraits = const {'vl': said};
      llm.fetchModelsError = LlmException('down');
      await select('vl');
      expect(container.read(selectedModelTraitsProvider).reported, said);
    });

    test('forgotten once the server lists the model saying nothing', () async {
      store.storedTraits = const {'txt': ModelTraits(vision: false)};
      llm.models = const [_textModel];
      await select('txt');
      expect(
        container.read(selectedModelTraitsProvider).reported,
        const ModelTraits(),
      );
      expect(store.storedTraits, isEmpty);
    });

    test('an image model takes pictures to work from', () async {
      llm.models = const [_imageModel];
      await select('img');
      expect(container.read(acceptsImagesProvider), isTrue);
    });
  });

  test('refresh() re-fetches and the latest result wins', () async {
    container.read(modelCatalogProvider);
    await settle();
    await settle();
    llm.models = const [_imageModel];
    await container.read(modelCatalogProvider.notifier).refresh();
    expect(container.read(modelCatalogProvider).models.value, [_imageModel]);
    expect(llm.fetchModelsCalls, 2);
  });

  group('context length', () {
    const qwen = AppSettings(api: ApiSettings(selectedModel: 'qwen'));

    Future<void> launch() async {
      container.read(modelCatalogProvider);
      await pumpEventQueue(times: 4);
    }

    test('the window the server reports is the one counted', () async {
      settingsStore.stored = qwen;
      llm.serverContextLength = (published: true, tokens: 65536);
      await launch();
      expect(container.read(contextLengthProvider), (
        tokens: 65536,
        reported: true,
      ));
      expect(store.storedContextLengths, {
        kDefaultBaseUrl: {'qwen': 65536},
      });
    });

    test('a server that publishes none leaves the setting', () async {
      settingsStore.stored = const AppSettings(
        api: ApiSettings(selectedModel: 'qwen', contextLength: 8192),
      );
      await launch();
      expect(container.read(contextLengthProvider), (
        tokens: 8192,
        reported: false,
      ));
      expect(container.read(contextLengthPublishedProvider), isFalse);
      expect(store.storedContextLengths, isEmpty);
    });

    test(
      'a server that publishes its windows, before it loads the model',
      () async {
        settingsStore.stored = qwen;
        llm.serverContextLength = (published: true, tokens: null);
        await launch();
        expect(container.read(contextLengthProvider).reported, isFalse);
        expect(container.read(contextLengthPublishedProvider), isTrue);
      },
    );

    test('what it said last stands until it says again', () async {
      settingsStore.stored = qwen;
      store.storedContextLengths = {
        kDefaultBaseUrl: {'qwen': 4096},
      };
      llm.serverContextLength = (published: true, tokens: null);
      await launch();
      expect(container.read(contextLengthProvider), (
        tokens: 4096,
        reported: true,
      ));

      // A chat answered since, the model loaded with another window.
      await container
          .read(modelCatalogProvider.notifier)
          .keepContextLength(
            baseUrl: kDefaultBaseUrl,
            model: 'qwen',
            report: (published: true, tokens: 65536),
          );
      expect(container.read(contextLengthProvider).tokens, 65536);
      expect(store.storedContextLengths, {
        kDefaultBaseUrl: {'qwen': 65536},
      });
    });

    test('kept under the server and model that answered', () async {
      settingsStore.stored = qwen;
      await launch();
      await container
          .read(modelCatalogProvider.notifier)
          .keepContextLength(
            baseUrl: 'http://elsewhere:11434/v1',
            model: 'gemma',
            report: (published: true, tokens: 4096),
          );
      // Not this server's, nor this model's.
      expect(container.read(contextLengthProvider), (
        tokens: const ApiSettings().contextLength,
        reported: false,
      ));
      expect(store.storedContextLengths, {
        'http://elsewhere:11434/v1': {'gemma': 4096},
      });
    });

    test('an image model is not asked', () async {
      settingsStore.stored = const AppSettings(
        api: ApiSettings(selectedModel: 'img'),
      );
      store.stored = const {'img': _image};
      llm.models = const [_imageModel];
      await launch();
      expect(llm.fetchContextLengthCalls, 0);
    });
  });
}
