import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/context_length.dart';
import '../../domain/models/model_info.dart';
import '../../domain/repositories/i_model_catalog_store.dart';
import '../../infrastructure/persistence/shared_preferences_model_catalog_store.dart';
import 'llm_provider.dart';
import 'settings_provider.dart';

/// Override in tests with an in-memory store.
final modelCatalogStoreProvider = Provider<IModelCatalogStore>(
  (_) => const SharedPreferencesModelCatalogStore(),
);

/// What the server lists under `/models`, plus the last known description
/// of the image models among them, of what its text models read and call,
/// and of the windows models run with.
class ModelCatalog {
  /// The live list: loading until the first fetch settles, then the
  /// result of the latest [ModelCatalogNotifier.refresh].
  final AsyncValue<List<ModelInfo>> models;

  /// Description of every image model the server ever listed, by id.
  /// Persisted, so it is right at launch before the first fetch completes
  /// and survives a server that is temporarily down.
  final Map<String, ImageModelInfo> imageModels;

  /// What the server last said each text model reads and calls, by id —
  /// for the models whose entry says it. Persisted like [imageModels], so
  /// a refresh, a launch or a server down for a moment does not take it
  /// back.
  final Map<String, ModelTraits> traits;

  /// The window each server last said it runs each model with. Persisted:
  /// a server says it only once it has loaded the model, and the counts
  /// must be right before that.
  final ContextLengthsByServer contextLengths;

  /// Base URLs whose server last said it publishes windows, so a model it
  /// has not loaded yet will have its window read rather than typed in.
  final Set<String> publishing;

  const ModelCatalog({
    required this.models,
    required this.imageModels,
    this.traits = const {},
    this.contextLengths = const {},
    this.publishing = const {},
  });

  ModelCatalog copyWith({
    AsyncValue<List<ModelInfo>>? models,
    Map<String, ImageModelInfo>? imageModels,
    Map<String, ModelTraits>? traits,
    ContextLengthsByServer? contextLengths,
    Set<String>? publishing,
  }) => ModelCatalog(
    models: models ?? this.models,
    imageModels: imageModels ?? this.imageModels,
    traits: traits ?? this.traits,
    contextLengths: contextLengths ?? this.contextLengths,
    publishing: publishing ?? this.publishing,
  );
}

final modelCatalogProvider =
    NotifierProvider<ModelCatalogNotifier, ModelCatalog>(
      ModelCatalogNotifier.new,
    );

/// Owns the `/models` fetch, the persisted caches of image models and of
/// what text models read and call, and the windows servers report
/// ([keepContextLength]).
///
/// Fetching is an action ([refresh]), not a derivation: it runs once at
/// startup, again whenever the connection changes, and when the user asks.
/// Keeping it here rather than in a `FutureProvider` means the cache write
/// is an ordinary effect of an action instead of a side effect hidden in
/// a provider's `build`.
class ModelCatalogNotifier extends Notifier<ModelCatalog> {
  /// The connection fields are edited keystroke by keystroke; wait for the
  /// user to pause before hitting a half-typed host.
  static const connectionDebounce = Duration(milliseconds: 400);

  late final Future<void> _loaded;
  int _fetchSequence = 0;
  Timer? _connectionTimer;

  @override
  ModelCatalog build() {
    // A new base URL or key is a new server: its model list replaces ours.
    // Selecting a model or editing the context length is not.
    ref.listen(settingsProvider.select((s) => (s.api.baseUrl, s.api.apiKey)), (
      _,
      _,
    ) {
      _connectionTimer?.cancel();
      _connectionTimer = Timer(connectionDebounce, () => unawaited(refresh()));
    });
    ref.onDispose(() => _connectionTimer?.cancel());
    _loaded = _load();
    unawaited(_loaded.then((_) => refresh()));
    return const ModelCatalog(models: AsyncLoading(), imageModels: {});
  }

  Future<void> _load() async {
    final store = ref.read(modelCatalogStoreProvider);
    final (imageModels, traits, contextLengths) = await (
      store.load(),
      store.loadTraits(),
      store.loadContextLengths(),
    ).wait;
    if (!ref.mounted) return;
    state = state.copyWith(
      imageModels: imageModels,
      traits: traits,
      contextLengths: contextLengths,
    );
  }

  /// Fetch the model list again. Concurrent calls are fine: only the
  /// latest one's result is applied.
  Future<void> refresh() async {
    final sequence = ++_fetchSequence;
    bool stale() => !ref.mounted || sequence != _fetchSequence;
    await _loaded;
    if (stale()) return;
    state = state.copyWith(models: const AsyncLoading());
    final List<ModelInfo> models;
    try {
      models = await ref.read(llmServiceProvider).fetchModels();
    } catch (e, st) {
      if (stale()) return;
      state = state.copyWith(models: AsyncError(e, st));
      return;
    }
    if (stale()) return;
    final imageModels = _merge(state.imageModels, models, (m) => m.image);
    final traits = _merge(
      state.traits,
      models,
      (m) => m.traits == const ModelTraits() ? null : m.traits,
    );
    final imagesChanged = !mapEquals(imageModels, state.imageModels);
    final traitsChanged = !mapEquals(traits, state.traits);
    state = state.copyWith(
      models: AsyncData(models),
      imageModels: imageModels,
      traits: traits,
    );
    final store = ref.read(modelCatalogStoreProvider);
    if (imagesChanged) await store.save(imageModels);
    if (traitsChanged) await store.saveTraits(traits);
    await refreshContextLength();
  }

  /// Ask the server what it says of the selected model's window. A chat
  /// reads it too, after its first answer (`ChatSession`).
  Future<void> refreshContextLength() async {
    await _loaded;
    if (!ref.mounted) return;
    final api = ref.read(settingsProvider).api;
    // An image model is weighed against no window.
    if (state.imageModels.containsKey(api.selectedModel)) return;
    final report = await ref.read(llmServiceProvider).fetchContextLength();
    await keepContextLength(
      baseUrl: api.baseUrl,
      model: api.selectedModel,
      report: report,
    );
  }

  /// Keep what the server at [baseUrl] said of [model]'s window. When it
  /// gives no number, the one it gave last stands.
  Future<void> keepContextLength({
    required String baseUrl,
    required String model,
    required ServerContextLength report,
  }) async {
    await _loaded;
    if (!ref.mounted) return;
    final (:published, :tokens) = report;
    final known = state.contextLengths;
    final newWindow =
        tokens != null && model.isNotEmpty && known[baseUrl]?[model] != tokens;
    if (!newWindow && published == state.publishing.contains(baseUrl)) return;
    final lengths = newWindow
        ? {
            ...known,
            baseUrl: {...?known[baseUrl], model: tokens},
          }
        : known;
    state = state.copyWith(
      contextLengths: lengths,
      publishing: published
          ? {...state.publishing, baseUrl}
          : ({...state.publishing}..remove(baseUrl)),
    );
    if (newWindow) {
      await ref.read(modelCatalogStoreProvider).saveContextLengths(lengths);
    }
  }

  /// [known] with what the server now lists: an id is set to what [of]
  /// reads in its entry, or forgotten when the entry says nothing of it;
  /// ids absent from the list are left as they were (the server may be a
  /// different one for a moment).
  static Map<String, V> _merge<V>(
    Map<String, V> known,
    List<ModelInfo> models,
    V? Function(ModelInfo model) of,
  ) {
    final merged = Map<String, V>.from(known);
    for (final m in models) {
      final value = of(m);
      if (value == null) {
        merged.remove(m.id);
      } else {
        merged[m.id] = value;
      }
    }
    return merged;
  }
}

/// Description of the selected model when it is an image generator,
/// `null` for a text LLM or an unknown model.
final selectedImageModelProvider = Provider<ImageModelInfo?>((ref) {
  final selected = ref.watch(
    settingsProvider.select((s) => s.api.selectedModel),
  );
  final known = ref.watch(modelCatalogProvider.select((c) => c.imageModels));
  return known[selected];
});

/// What the selected text model reads and calls: what the server last
/// said of it, else what the user says.
final selectedModelTraitsProvider = Provider<EffectiveTraits>((ref) {
  final (model, declared) = ref.watch(
    settingsProvider.select(
      (s) => (s.api.selectedModel, s.api.modelTraits[s.api.selectedModel]),
    ),
  );
  final reported = ref.watch(
    modelCatalogProvider.select((c) => c.traits[model]),
  );
  return EffectiveTraits(
    reported: reported ?? const ModelTraits(),
    declared: declared ?? const ModelTraits(),
  );
});

/// Whether a picture attached now has somewhere to go: an image model
/// works from it, a text model reads it if it has vision. The composer
/// refuses pictures without it, and the panel shows Photo Metadata only
/// with it.
final acceptsImagesProvider = Provider<bool>(
  (ref) =>
      ref.watch(selectedImageModelProvider) != null ||
      ref.watch(selectedModelTraitsProvider.select((t) => t.vision)),
);

/// The window the selected model runs with, which every count is made
/// against: what the server reported, else the user's setting.
final contextLengthProvider = Provider<ContextLength>((ref) {
  final (baseUrl, model, setting) = ref.watch(
    settingsProvider.select(
      (s) => (s.api.baseUrl, s.api.selectedModel, s.api.contextLength),
    ),
  );
  final reported = ref.watch(
    modelCatalogProvider.select((c) => c.contextLengths[baseUrl]?[model]),
  );
  return reported == null
      ? (tokens: setting, reported: false)
      : (tokens: reported, reported: true);
});

/// Whether the selected server publishes its windows: a model it has not
/// loaded yet will have its window read from it, not typed in.
final contextLengthPublishedProvider = Provider<bool>((ref) {
  final baseUrl = ref.watch(settingsProvider.select((s) => s.api.baseUrl));
  return ref.watch(
    modelCatalogProvider.select((c) => c.publishing.contains(baseUrl)),
  );
});
