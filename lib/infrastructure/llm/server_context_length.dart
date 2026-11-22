/// Where a server publishes the window it runs a model with.
///
/// The OpenAI API has no field for a window: a request cannot set one
/// (Ollama's `/v1` ignores `options.num_ctx`), and no endpoint tells it.
/// It is the server's own setting, so it is read beside the API, from the
/// servers that publish it:
///
/// - Ollama: `GET /api/ps`, next to its `/v1`, lists the loaded models,
///   each with the `context_length` it was loaded with — the window it
///   picked for the machine's memory, or the one its settings ask for. A
///   model it has not loaded yet is not listed.
///
/// Any other answer (a 404, a page) means the server publishes none.
library;

import '../../domain/models/context_length.dart';

/// `/api/ps` beside the OpenAI API at [baseUrl], whose `/v1` it replaces.
/// `null` when [baseUrl] is not an http(s) URL.
Uri? runningModelsUri(String baseUrl) {
  final base = Uri.tryParse(baseUrl.trim());
  if (base == null || !const {'http', 'https'}.contains(base.scheme)) {
    return null;
  }
  var path = base.path;
  if (path.endsWith('/')) path = path.substring(0, path.length - 1);
  if (path.endsWith('/v1')) path = path.substring(0, path.length - 3);
  return base.replace(path: '$path/api/ps');
}

/// What an `/api/ps` [body] says of [model]: published when [body] is such
/// a listing, with the model's window when the model is in it.
ServerContextLength readRunningModels(Object? body, String model) {
  final models = body is Map ? body['models'] : null;
  if (models is! List) return (published: false, tokens: null);
  for (final entry in models) {
    if (entry is! Map) continue;
    if (entry['name'] != model && entry['model'] != model) continue;
    final length = entry['context_length'];
    if (length is num && length > 0) {
      return (published: true, tokens: length.toInt());
    }
  }
  return (published: true, tokens: null);
}
