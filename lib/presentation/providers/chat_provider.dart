import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/chat/chat_session.dart';
import '../../application/chat/chat_session_deps.dart';
import '../../application/chat/chat_session_manager.dart';
import '../../application/llm_hooks/llm_hook_registry.dart';
import 'database_provider.dart';
import 'effective_settings_provider.dart';
import 'llm_provider.dart';
import 'mcp_provider.dart';
import 'model_catalog_provider.dart';
import 'settings_provider.dart';

/// Singleton registry of streaming chat sessions. One instance for the
/// whole app — created lazily, disposed only on app shutdown.
///
/// The resolver closure is invoked once per send: it reads the currently
/// active settings and services via `ref.read`, so each send captures the
/// state the user sees at that moment, and its tool rounds and retries
/// keep that snapshot.
final chatSessionManagerProvider = Provider<ChatSessionManager>((ref) {
  final manager = ChatSessionManager(
    resolveDeps: () {
      final api = ref.read(settingsProvider).api;
      final catalog = ref.read(modelCatalogProvider.notifier);
      return ChatSessionDeps(
        llm: ref.read(llmServiceProvider),
        mcpService: ref.read(mcpServiceProvider),
        conversations: ref.read(conversationRepositoryProvider),
        messages: ref.read(messageRepositoryProvider),
        attachments: ref.read(attachmentRepositoryProvider),
        activeServers: ref.read(activeMcpServersProvider),
        modelName: api.selectedModel,
        effectiveSystemPrompt: ref.read(effectiveSettingsProvider).systemPrompt,
        profile: ref.read(requestProfileProvider),
        budget: ref.read(contextBudgetProvider),
        hooks: defaultLlmHookRegistry,
        // Kept under this send's server and model, whatever is selected by
        // the time it answers.
        onServerContextLength: (report) => unawaited(
          catalog.keepContextLength(
            baseUrl: api.baseUrl,
            model: api.selectedModel,
            report: report,
          ),
        ),
      );
    },
  );
  // Fire-and-forget: Riverpod dispose can't be async.
  ref.onDispose(() => manager.disposeAll().ignore());
  return manager;
});

/// Per-conversation session handle. Returns the same [ChatSession]
/// reference for the lifetime of the session in the manager — the
/// widget then listens to `session.state` via `ValueListenableBuilder`
/// for reactive lifecycle updates, and reads actual message content
/// from `conversationMessagesProvider` (which watches the database).
///
/// The provider's `ref.onDispose` releases an observer slot on the
/// manager so LRU eviction can reclaim the session if no widget is
/// watching it. While at least one widget watches, the session is
/// pinned — its `ValueNotifier` cannot be torn down under the UI.
final chatSessionProvider = Provider.autoDispose.family<ChatSession, String>((
  ref,
  conversationId,
) {
  final manager = ref.watch(chatSessionManagerProvider);
  final session = manager.getOrCreate(conversationId);
  manager.acquire(conversationId);
  ref.onDispose(() => manager.release(conversationId));
  return session;
});
