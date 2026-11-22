import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/chat/context_budget.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/request_profile.dart';
import '../../domain/services/i_llm_service.dart';
import '../../infrastructure/llm/llm_service.dart';
import 'effective_settings_provider.dart';
import 'model_catalog_provider.dart';
import 'settings_provider.dart';

/// The HTTP client for the configured server. Rebuilt only when the
/// connection settings change — sampling and image options travel with
/// each request as a [RequestProfile] (see [requestProfileProvider]).
final llmServiceProvider = Provider<ILlmService>((ref) {
  final (baseUrl, apiKey, model) = ref.watch(
    settingsProvider.select(
      (s) => (s.api.baseUrl, s.api.apiKey, s.api.selectedModel),
    ),
  );
  return LlmService.fromSettings(
    apiSettings: ApiSettings(
      baseUrl: baseUrl,
      apiKey: apiKey,
      selectedModel: model,
    ),
  );
});

/// What the next send carries besides the messages: the effective
/// sampling parameters for a text model, the effective image options for
/// an image model (less what it decides alone) — with how it is asked.
final requestProfileProvider = Provider<RequestProfile>((ref) {
  final imageModel = ref.watch(selectedImageModelProvider);
  if (imageModel != null) {
    final image = ref.watch(effectiveSettingsProvider.select((s) => s.image));
    return ImageRequestProfile(
      image: image.sentTo(imageModel),
      api: imageModel.api,
    );
  }
  final generation = ref.watch(
    effectiveSettingsProvider.select((s) => s.generation),
  );
  return TextRequestProfile(generation: generation);
});

/// What the next send may carry, and so what its history loses first.
///
/// An image request gets no budget: the server reads the images the
/// client re-sends and ignores the window this setting describes, so
/// there is nothing here to weigh.
final contextBudgetProvider = Provider<ContextBudget>((ref) {
  if (ref.watch(selectedImageModelProvider) != null) {
    return const ContextBudget.unlimited();
  }
  final settings = ref.watch(effectiveSettingsProvider);
  final vision = ref.watch(selectedModelTraitsProvider.select((t) => t.vision));
  final kept = settings.imageHistoryLimit;
  return ContextBudget(
    contextLength: ref.watch(contextLengthProvider).tokens,
    answerTokens: settings.generation.maxTokens,
    // A model without vision is sent no picture at all.
    imageLimit: vision ? (kept > 0 ? kept : null) : 0,
  );
});
