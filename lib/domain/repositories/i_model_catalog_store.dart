import '../models/context_length.dart';
import '../models/model_info.dart';

/// Where the last known description of the server's models is kept between
/// launches: its image models by id, what its text models read and call,
/// and the windows it reported.
///
/// This is a cache of what the server reported, not a user setting — which
/// is why it is not part of `AppSettings`. It exists so the app knows the
/// selected model is an image generator, what it reads and calls, and the
/// window it runs with, before the server is asked again.
abstract interface class IModelCatalogStore {
  /// Empty when nothing has been saved yet or the payload is unreadable.
  Future<Map<String, ImageModelInfo>> load();

  Future<void> save(Map<String, ImageModelInfo> imageModels);

  /// Empty when nothing has been saved yet or the payload is unreadable.
  Future<Map<String, ModelTraits>> loadTraits();

  Future<void> saveTraits(Map<String, ModelTraits> traits);

  /// Empty when nothing has been saved yet or the payload is unreadable.
  Future<ContextLengthsByServer> loadContextLengths();

  Future<void> saveContextLengths(ContextLengthsByServer lengths);
}
