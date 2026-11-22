import 'dart:convert';

import 'package:logging/logging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/context_length.dart';
import '../../domain/models/model_info.dart';
import '../../domain/repositories/i_model_catalog_store.dart';

final _log = Logger('ModelCatalogStore');

/// [IModelCatalogStore] on top of `shared_preferences`, one JSON object per
/// cache — deliberately separate keys from the settings blob, so a cache of
/// server data never rides along with user preferences.
class SharedPreferencesModelCatalogStore implements IModelCatalogStore {
  static const _key = 'model_catalog.image_models';
  static const _contextLengthsKey = 'model_catalog.context_lengths';
  static const _traitsKey = 'model_catalog.traits';

  const SharedPreferencesModelCatalogStore();

  @override
  Future<Map<String, ImageModelInfo>> load() => _read(
    _key,
    'model catalog',
    (value) => ImageModelInfo.fromJson(value as Map<String, dynamic>),
  );

  @override
  Future<void> save(Map<String, ImageModelInfo> imageModels) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        for (final e in imageModels.entries) e.key: e.value.toJson(),
      }),
    );
  }

  @override
  Future<Map<String, ModelTraits>> loadTraits() => _read(
    _traitsKey,
    'model traits',
    (value) => ModelTraits.fromJson(value as Map<String, dynamic>),
  );

  @override
  Future<void> saveTraits(Map<String, ModelTraits> traits) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _traitsKey,
      jsonEncode({for (final e in traits.entries) e.key: e.value.toJson()}),
    );
  }

  @override
  Future<ContextLengthsByServer> loadContextLengths() => _read(
    _contextLengthsKey,
    'context lengths',
    (models) => {
      for (final m in (models as Map<String, dynamic>).entries)
        m.key: m.value as int,
    },
  );

  @override
  Future<void> saveContextLengths(ContextLengthsByServer lengths) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_contextLengthsKey, jsonEncode(lengths));
  }

  /// The JSON object under [key], each value read by [decode]. Empty when
  /// nothing was saved or the payload is unreadable: a cache is rebuilt
  /// from the server, never trusted half-read.
  Future<Map<String, T>> _read<T>(
    String key,
    String what,
    T Function(Object? value) decode,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(key);
    if (json == null) return {};
    try {
      final raw = jsonDecode(json) as Map<String, dynamic>;
      return {for (final e in raw.entries) e.key: decode(e.value)};
    } on FormatException catch (e, st) {
      _log.warning('Corrupted $what JSON, ignoring', e, st);
    } on TypeError catch (e, st) {
      _log.warning('Unexpected $what JSON shape, ignoring', e, st);
    }
    return {};
  }
}
