# SpecterChat - Development Guide

## Project Overview
SpecterChat is a lightweight cross-platform MCP chat client built with Flutter/Dart.
Desktop only — **macOS first**, then Windows and Linux.

## Tech Stack
- **UI**: Flutter 3.50+ (latest stable) with Material 3 from
  `package:material_ui` — never `package:flutter/material.dart`, deprecated
  since 3.50. flutter_markdown_plus still builds with the SDK's Material:
  `legacyMaterialBridge` (`core/theme.dart`, the `MaterialApp.builder` of
  the app and of `pumpApp`) hands it the app's theme, and
  `_markdownStyleSheetOf` stands in for `MarkdownStyleSheet.fromTheme`.
  Both go once the package moves to material_ui
  (`test/core/legacy_material_bridge_test.dart` with them)
- **Window**: window_manager's native API (`WindowManager.instance
  .getCurrent()`), not `legacy.dart`
- **State management**: Riverpod (StateNotifier pattern)
- **HTTP**: Dio
- **Database**: Drift (SQLite)
- **Models**: Freezed + json_serializable
- **Markdown**: flutter_markdown_plus
- **Dates**: intl, formats only (the UI is not localised: no
  flutter_localizations)

## Architecture

Layered, dependency direction strictly inward. Enforced by
`test/architecture_test.dart` (import rules) — run it before moving code.

```
lib/
  main.dart            — App entry point, window config; the stored
                         settings are loaded before the first frame
                         (`SettingsNotifier.loaded`), so nothing is built
                         on the defaults first
  core/                — Theme, logging, app identity, id generation, HTTP
                         User-Agent client. Depends on no other layer.
  core/                — … plus image_mime (magic-byte sniffer, accepted
                         formats, pixel size read from the header).
  domain/              — Pure Dart. Freezed models, repository and service
                         contracts (I*Repository, ILlmService, IMcpService,
                         LlmHook), ChatSessionState, CancellationToken.
                         No Flutter widgets, Dio, Drift, Riverpod, mcp_dart,
                         dart:ui.
    models/            — app_settings, mcp_server_state (runtime, not
                         persisted), conversation, conversation_settings,
                         effective_settings, message, image_settings,
                         model_info (+ ModelTraits / EffectiveTraits:
                         what a text model reads and calls), annotation,
                         request_profile (what a
                         request carries: text sampling vs image options),
                         photo_metadata (PhotoMetadata = PhotoSummary +
                         the verbatim PhotoMetadataBlocks; the
                         PhotoMetadataRef an image block keeps; AiOrigin),
                         message_stats (GenerationStats / ToolCallStats:
                         what a message was produced with and measured at),
                         request_context (the system prompt as sent and the
                         tool definitions a request carried),
                         context_length (ContextLength: the window and
                         whether the server reported it)
    repositories/      — i_conversation_repository, i_message_repository,
                         i_attachment_repository, i_settings_store,
                         i_model_catalog_store
    services/          — i_llm_service (StreamEvent), i_mcp_service,
                         llm_hook, cancellation_token, i_image_normalizer,
                         i_annotation_renderer, i_image_io (dialogs +
                         clipboard), i_photo_metadata_codec, i_file_saver
                         (non-image "Save as…"), i_link_opener
  application/         — Use cases. Depends on core + domain only.
    chat/              — ChatSession (streaming worker), ChatSessionManager
                         (LRU registry), ChatSessionDeps, ChatLogic (pure),
                         StreamAccumulator, GenerationRecorder (a turn's
                         stats), StreamingPersister, ToolExecutor,
                         message_writes (the one transactional "row + blobs"
                         write every message with images goes through),
                         ContextBudget + trimHistory (what one request may
                         carry, and what the history loses to fit)
    conversations/     — ConversationActions (create / fork / rename / delete),
                         ConversationExporter (JSON export), runStartsOf /
                         runsOf (the one split of a history into runs)
    mcp/               — ActiveMcpServer + findServerForTool, content → text
    llm_hooks/         — LlmHookRegistry + per-model hooks (qwen3)
    links/             — LinkFollower: opens a link through ILinkOpener
                         if followableLink lets it
    images/            — PendingImage (composer draft entry + slot maths),
                         DrawingSession (editor state machine), Annotation
                         History/Geometry, expandPendingImages (outgoing
                         bytes via IAnnotationRenderer), annotation prompt
                         template, ImageExporter ("Save as…" with the
                         photo metadata the user keeps),
                         stored_photo_metadata (load / copy the blocks
                         attachment behind a PhotoMetadataRef; a stored
                         block as a DescribedImage)
  infrastructure/      — Implementations of domain contracts.
    llm/               — LlmService (Dio), OpenAiCodec (wire format incl.
                         the per-profile request body), SseThinkSplitter,
                         server_context_length (where a server publishes
                         its window: Ollama's /api/ps)
    mcp/               — McpService (mcp_dart), vendored transport
    persistence/       — AppDatabase (schema + migrations only),
                         ConversationRepository, MessageRepository,
                         AttachmentRepository, SharedPreferencesSettingsStore,
                         SharedPreferencesModelCatalogStore
    images/            — UiImageNormalizer (dart:ui decode/downscale),
                         DesktopImageIo (file_selector + pasteboard),
                         ExifPhotoMetadataCodec (pure-Dart EXIF read/write)
    files/             — DesktopFileSaver (file_selector save dialog)
    links/             — SystemLinkOpener (url_launcher, external app)
  presentation/        — Riverpod + Flutter.
    providers/         — One file per concern. Controllers live here:
                         ConversationController (selection + actions),
                         McpConnectionController (runtime MCP state),
                         ConversationSettingsNotifier (optimistic mirror;
                         the debounced write lives in ConversationActions),
                         ModelCatalogNotifier (owns the /models fetch, the
                         persisted image-model cache and the windows
                         servers report; contextLengthProvider,
                         selectedModelTraitsProvider,
                         acceptsImagesProvider),
                         ComposerNotifier
                         (pending images per conversation), image service
                         providers, requestProfileProvider,
                         conversationExporterProvider
    rendering/         — dart:ui code that is not a widget: AnnotationPainting
                         (shared by the editor's CustomPainter and the PNG
                         export), UiAnnotationRenderer, decode helpers. No
                         Flutter widgets, no providers.
    ui/                — app_shell, chat/ (ChatView = list + drop zone,
                         ChatComposer = text + images), sidebar_left/,
                         sidebar_right/ (mcp/ sub-folder), widgets/. UI never
                         imports infrastructure nor the desktop plugins;
                         business rules go through application/ or a provider.
```

Rules that keep it that way:

- **Domain contracts live with their consumers**, not their
  implementations. New service? Interface in `domain/services`, class in
  `infrastructure/`, provider in `presentation/providers`. One exception,
  on purpose: `UiAnnotationRenderer` lives in `presentation/rendering`
  because it draws with the same `AnnotationPainting` the editor's
  `CustomPainter` uses, and `ui/` may not import infrastructure.
- **Widgets do not call repositories.** They call a controller/notifier or
  the `ChatSession` handle. Create/fork/delete a conversation only via
  `conversationControllerProvider`.
- **Widgets do not call platform plugins.** File dialogs and the image
  clipboard go through `IImageIo` (`imageIoProvider`), links through
  `LinkFollower` (`linkFollowerProvider`), never the raw `ILinkOpener`;
  the only plugin a widget touches is `desktop_drop`'s `DropTarget`.
  Enforced by `architecture_test`.
- **`McpServerConfig` is persisted, `McpServerState` is not.** Never add
  runtime fields (connection, tool lists) to the config model. Same rule
  for what the server reports about its models: that is a cache, kept in
  `IModelCatalogStore` under its own key, never in `AppSettings`.
- **Per-request settings travel with the request.** `LlmService` holds
  only the connection (`llmServiceProvider` is built from base URL, key
  and model alone); sampling parameters or image options arrive as a
  `RequestProfile` in `ChatSessionDeps` (resolved by
  `requestProfileProvider`). Moving a slider must not rebuild the HTTP
  client. A new kind of backend is a new profile case in
  `OpenAiCodec.requestBody`, nothing else — unless it is asked at
  another endpoint: an `ImageRequestProfile` carries its `ImageApi`, and
  `LlmService` routes an `imagesEndpoint` turn to `/images/generations`
  (`OpenAiCodec.imagesRequestBody`), through the same event reader.
  The profile is also what answers "what does this request carry":
  `imageIdsSent(history)` (what the session loads) and `forTurn` (the
  profile as one turn sends it, which is the one its stats record).
- **Editor and composer logic is not widget state.** `DrawingSession`
  (application) is the annotation editor; `_AnnotationEditorState` only
  maps pixels to normalised points and calls `setState`. `ComposerNotifier`
  owns the pending images; `ChatComposer` owns the text controller and
  turns refusals into snackbars.
- **A history is cut on run boundaries, never inside one.**
  `runStartsOf` is the one place that decides where a run starts, and
  `trimHistory` may only drop whole ones: anything finer separates a tool
  call from the result answering it, which the server then refuses.
- **`ORDER BY id` is the canonical message order.** `generateId()` is a
  monotonic UUIDv7 (`core/id_gen.dart`); never mint ids any other way.
- **Cancellation is a domain concept** (`CancellationToken`,
  `StreamCancelled`). Transports map it to their own primitive; the chat
  pipeline must treat a cancelled turn differently from a finished one
  (no tool round, no retry).
- Text styles: use `context.specterStyles` tokens (`caption`, `small`,
  `smallMuted`, `monospace`, `sectionLabel`, `textMuted/Faint/Subtle`)
  rather than inline `TextStyle(... withValues(alpha: …))`.

## Tests

```
test/
  architecture_test.dart   — layer import rules
  support/                 — in-memory fakes (repos, LLM, MCP, settings
                             store) and `pumpApp` widget harness (loads
                             the stored settings before building, as
                             `main` does)
  core/ domain/ application/ infrastructure/ presentation/
                           — mirror lib/; widget tests in presentation/ui
```

`ChatSession` is fully covered with fakes (stop mid tool-call, cancel after
done, hallucination retry, errors, dispose). Keep it that way when touching
the pipeline.

## Build & Run
```bash
flutter pub get
dart run build_runner build
# Drift migration-test helpers are gitignored — generate once after cloning,
# or `flutter analyze` / `flutter test` fail on
# test/infrastructure/persistence/migration_test.dart
dart run drift_dev schema generate --data-classes --companions \
  drift_schemas/ test/infrastructure/persistence/generated_migrations/
flutter run -d macos       # macOS (primary)
flutter run -d linux       # Linux (DevContainer)
```

## Releases

Claude makes the releases, start to finish: the user no longer does any
step by hand. One is made when the user asks for it.

**CI runs on `v*` tags only** (`.github/workflows/release.yml`), never on
a branch: CI minutes are spent on releases. No branch, PR or
`workflow_dispatch` trigger, and no run started on `main` to check
something before tagging. Pushing `main` runs nothing.

1. **Version.** Semantic versioning; below 1.0.0 the *minor* number
   carries breaking changes (a removed setting, a changed default that
   changes replies), the patch number fixes only. Look at what changed
   since the last tag (`git log <last-tag>..HEAD`, the database schema,
   the settings models) and decide.
2. **CHANGELOG.** A `## [X.Y.Z] - YYYY-MM-DD` entry above the previous
   one, `## [Unreleased]` left empty above it: a summary paragraph (what
   the version is about, whether the database changed, what going back
   to the previous version keeps), then `### Added` / `### Changed` /
   `### Removed` / `### Fixed` / `### Security` — Keep a Changelog's
   sections only. Written for the app's users, bold lead per item;
   facts checked in the code at the previous tag (old defaults, what was
   sent), never from memory. Name only the current models (see Key
   Architecture Decisions).
3. **`pubspec.yaml` version** `X.Y.Z+N`, N the previous build number
   plus one (the workflow injects the tag's version anyway).
4. **Verify before tagging**, locally: `flutter analyze` (zero issues),
   `flutter test`, `flutter build macos --release`, and the Linux test
   job in a clean `ubuntu:24.04` container with only the packages the
   workflow installs. Windows is only built by the tag's run.
5. **Commit on `main`** ("Release X.Y.Z": the CHANGELOG entry and the
   version), no Claude attribution, and push.
6. **Publish**: `gh release create vX.Y.Z --target main --title vX.Y.Z
   --notes-file <notes>`, which creates the tag and starts the workflow.
   The notes are the release template every earlier release uses:

   ```
   ## What's Changed

   <the CHANGELOG entry, without its "## [X.Y.Z]" heading>

   **Full Changelog**: https://github.com/YV17labs/SpecterChat/compare/v<previous>...vX.Y.Z
   ```
7. **Watch the run** (`gh run watch`) until every job passes and the
   release holds its four installers (`.dmg`, `-setup.exe`, `.AppImage`,
   `.deb`); report the result and the release link.
8. **If the run fails**: fix on `main` (verified locally as in 4), then
   `gh release delete vX.Y.Z --cleanup-tag --yes` and create it again as
   in 6, with the same notes. That is the only retry.

## Code Generation
After modifying any Freezed model or Drift database:
```bash
dart run build_runner build
```

## Database Migrations (Drift)
The database uses Drift. Current schema version: **10**
(`schemaVersion` in `lib/infrastructure/persistence/database.dart`).

### Schema version history
- **v1** — Initial schema: `conversations` + `messages` tables
- **v2** — Index `idx_messages_conversation_id` on `messages.conversation_id`
- **v3** — `completion_tokens` + `duration_ms` columns on `messages`
- **v4** — `settings` JSON column on `conversations`
- **v5** — `last_prompt_tokens` column on `conversations`
- **v6** — `is_streaming` + `updated_at` on `messages`, for incremental
  streaming persistence across conversation switches and restarts
- **v7** — `attachments` table; image bytes move out of message content JSON
- **v8** — Ids standardised to UUIDv7 so `ORDER BY id` is a strict total
  order. Every row read and write depends on this invariant.
- **v9** — `stats` JSON column on `messages` (`MessageStats`). First step
  that keeps the user's data.
- **v10** — `request_contexts` table: the system prompt as sent and the
  tool definitions, once per change in a conversation

### Migrations keep the data from v8 on
`onUpgrade` has two regimes:

```dart
onUpgrade: (Migrator m, int from, int to) async {
  if (from < 8) {
    // drop messages, conversations (+ attachments from v7), createAll,
    // recreate both indices — then return
  }
  if (from < 9) await m.addColumn(messages, messages.stats);
  if (from < 10) await m.createTable(requestContexts);
},
```

Below v8 the rows are still discarded: pre-UUIDv7 ids could not guarantee
the ordering invariant, and `createAll` builds the current schema
directly. From v8 on every bump is an incremental step that keeps the
user's history — never add a `deleteTable` there. Every released build so
far (0.5.0 → 0.7.3) carries schema v8, so updating from any of them keeps
everything.

`prepareDatabaseFile` runs before the file is opened (it reads the
`user_version` from the header, four bytes at offset 60):

- a file this build would migrate is copied next to itself first
  (`specter.db.v9.backup`, once per source version), so a migration that
  goes wrong still leaves the history somewhere;
- a file written by a **later** build is set aside
  (`specter.db.v11.newer`) and the app starts on a fresh one. Drift calls
  `onUpgrade` whenever the versions differ, in *either* direction
  (`hadUpgrade => versionBefore != versionNow`), and every build up to
  0.7.3 recreated its tables there: opening a newer database with one of
  those empties it. That is how a real conversation history was lost.

### How to add a migration
1. Change the table definition in
   `lib/infrastructure/persistence/database.dart` (schema + migrations
   only — queries live in the repositories next to it)
2. Increment `schemaVersion`
3. Add its step to `onUpgrade` (`if (from < 10) await m.addColumn(...)`),
   after the existing ones; the `from < 8` branch needs nothing
4. Update `onCreate` too if new installs need more than `createAll`
5. Regenerate: `dart run build_runner build`
6. Export the schema snapshot:
```bash
dart run drift_dev schema dump lib/infrastructure/persistence/database.dart drift_schemas/
```
7. Regenerate the migration test helpers:
```bash
dart run drift_dev schema generate --data-classes --companions drift_schemas/ test/infrastructure/persistence/generated_migrations/
```
8. Add a migration test in `test/infrastructure/persistence/migration_test.dart`
   (the v8 → v9 one writes rows with the old schema's helpers and reads
   them back through `MessageRepository`)
9. Run tests: `flutter test test/infrastructure/persistence/`

### Schema snapshots
Snapshots live in `drift_schemas/` as JSON; test helpers are generated into
`test/infrastructure/persistence/generated_migrations/`, which is gitignored —
step 7 must be run once on a fresh clone or `flutter analyze` and
`flutter test` fail.

Only **v1, v2, v6, v7, v8, v9 and v10** have snapshots. v3, v4 and v5
were never exported, so no test covers those transitions.

### Runtime safety
- `PRAGMA foreign_keys = ON` is enforced in `beforeOpen`
- `beforeOpen` also clears any `is_streaming` flag left set by a crash
- Indices are created in both `onCreate` and `onUpgrade`
- `DateTime` columns are stored with one-second precision; recency
  ordering breaks ties on `id` (UUIDv7)

## Images

Both directions are first-class; the wire protocol is the one described in
`../pictor/PROTOCOL.md` (Pictor: OpenAI chat completions + extension
fields). Since protocol 0.3.0 the extension object is named `generation`
everywhere (model entry, request body, `images[]` meta); it was
`specterforge` before, and `parseModelInfo` still accepts that key on read.

**User → model.** `ChatSession.sendMessage(text, images: [...])` takes
`DescribedImage`s (domain: bytes, MIME type, photo metadata, AI origin) and
writes one `ContentBlock.image` per image (`ChatLogic.buildUserMessage`,
which returns the row and its blobs as one `MessageWrite`), bytes in the
`attachments` table, in the same transaction as the message row (same
rule as tool-result images). Input paths, all landing in `ComposerNotifier`
(`composerProvider(conversationId)`, auto-disposed with the view):
- attach button → `IImageIo.pickImages` (`DesktopImageIo` on
  `file_selector`; macOS needs the `files.user-selected.read-write`
  entitlement, present in both `.entitlements` files)
- drag-and-drop → `desktop_drop.DropTarget` around the whole `ChatView`,
  forwarded to `ChatComposerState.attachFiles`
- Cmd/Ctrl+V → `ChatInputArea` consumes the chord and `ChatComposer`
  decides: `IImageIo.readClipboardImage` present → attach, else plain-text
  paste at the caret
- every source goes through `IImageNormalizer` (`UiImageNormalizer`): MIME
  sniffed from magic bytes (`core/image_mime.dart`, png/jpeg/webp/gif only),
  longest side capped at 2048 px (re-encoded as PNG); at most
  `kMaxPendingImages` outgoing images (`PendingImageStrip` shows them)

**Annotation.** A pending image can be annotated (`AnnotationEditor` →
`DrawingSession`); the `Annotation` (normalised coordinates, domain) is kept
on the `PendingImage` and only rendered at send time by
`expandPendingImages` through `IAnnotationRenderer`: annotated copy, then
mask, then original, per the editor's options. A render failure restores
the draft. `annotationPromptTemplate` pre-fills an empty composer with the
colours used. "Annotate & reuse" on a bubble goes through the one-shot
`imageReuseProvider`, like `chatInputInjectionProvider`; its `request`
loads the block's photo metadata (`describeStoredImage`) before handing
the `DescribedImage` over.

**Image models.** `ModelCatalogNotifier` owns the `/models` fetch (at
startup, on base URL / key change, on refresh) and merges the image-model
descriptions and what text models read and call ("Model traits") into
`IModelCatalogStore`; `selectedImageModelProvider` reads that cache so the
panel is right before the first fetch.
`requestProfileProvider` turns the selection into a `TextRequestProfile`
or `ImageRequestProfile`, snapshotted per send in `ChatSessionDeps`.

**Images ride on `user` messages.** The OpenAI schema takes an `image_url`
part there only; an assistant message takes `text` and `refusal` parts. A
generated image still has to come back for "now make it blue" to edit it,
so `buildMessages` puts it in a `user` message right after the turn that
made it — after its tool results when that turn called tools, since
nothing may come between a `tool_calls` message and the results answering
it. `AssistantImagePlacement.inline` is the one exception, and only for
the image profile: Pictor reads the image back on the assistant turn
itself (`PROTOCOL.md`), which is how it edits what it made.

**Model → user.** `LlmService._parseChunk` understands two extra fields on
`delta`:
- `progress` → `ProgressDelta(GenerationProgress)`; the session mirrors
  it into `SessionStreaming.progress` (transient, never persisted) and
  `MessageBubble` renders a `GenerationProgressBar` instead of the dots
- `images[]` (OpenRouter shape, `image_url.url` as data URL or a URL fetched
  through the same Dio client — without the API key when it points at
  another origin than the base URL: the key is the API server's)
  → `ImageDelta`; the session stores the bytes
  as an attachment bound to the streaming placeholder row *before* the next
  upsert references them, and `ChatLogic.buildAssistantMessage` appends the
  image blocks after the text block. An image-only turn counts as
  sendable. A `data: {"error": …}` event mid-stream ends the turn with
  `StreamError`.

The SSE reader decodes through `utf8.decoder` (multi-byte characters may
straddle packets) and only re-scans the buffer when a newline arrives, so a
multi-megabyte image line does not get re-split on every packet. `data:`
is read with or without the space after it.

**A turn's stream ends on exactly one terminal event and never fails.**
`LlmService._postEvents` is where that is kept: `_readEvents` does the
request and the parsing with nothing caught, and `_postEvents` turns a
transport error or a parser that throws into a `StreamError` — the last
event, whatever the server sends after it. It re-yields with `await for`,
never `yield*`: that hands a stream's error straight to the listener, past
the `catch`, and `ChatSession` would then never finish the turn (its row
left `is_streaming`).

**Annotations (local editing).** Qwen-Image-2.1 edits a region when the
reference image carries coloured outlines and the prompt names the colour
("in the red area…"); it also accepts a separate black-and-white mask. The
pieces, inward to outward:
- `domain/models/annotation.dart` — `Annotation` (ordered `AnnotationShape`
  list: freehand / ellipse / rectangle in one of five `AnnotationColor`s,
  or a colourless `MaskStroke`), normalised `[0, 1]` coordinates and
  `StrokeWidth` as a fraction of the longest side, so one document renders
  identically on the preview and on the full-size original. Freezed + JSON.
- `application/images/` — `AnnotationHistory` (immutable undo/redo, bounded),
  `AnnotationGeometry` (aspect-aware hit-testing for the eraser) and
  `DrawingSession`: the whole editor as an immutable value (tool, colour,
  width, gesture in progress, options, slot rules). Every transition is a
  unit test; the widget only maps pixels to normalised points.
- `presentation/rendering/` — `annotation_painting.dart` is the single
  painter used by both the editor canvas and the export
  (`UiAnnotationRenderer`, the `IAnnotationRenderer`: annotated copy at the
  original pixel size, mask white-on-black with outlines filled).
- `presentation/ui/chat/annotation/` — `AnnotationEditor` (tools Pen /
  Ellipse / Rectangle / Mask brush / Eraser, swatches, 3 widths,
  undo/redo/clear, mask preview, ⌘Z / ⇧⌘Z / Esc) is opened through
  `showAnnotationEditor`, which decodes the image once and owns its
  lifetime.
- A `PendingImage` (application) keeps the untouched original plus the
  editor's `AnnotationResult` (`annotation`, `includeMask`,
  `keepOriginal`; `null` when nothing is drawn); nothing is rendered until
  send, when `expandPendingImages` produces annotated copy → mask →
  original in that order (each entry counts `outgoingCount` against the
  `kMaxPendingImages` cap). The editor opens from the thumbnail (tap or
  pencil) and from any image in the conversation ("Annotate & reuse" hover
  action → `imageReuseProvider` → `ChatComposer`). Applying into an empty
  composer inserts `annotationPromptTemplate` ("In the red area: …").

**Photo metadata.** Everything a photo's file says about it is kept, not a
list of known fields — the user's requirement is that no metadata is ever
lost, including kinds that do not exist yet. `IPhotoMetadataCodec`
(`ExifPhotoMetadataCodec`, pure Dart) reads, in `ComposerNotifier.attach`
and *before* the normaliser may re-encode it away, a `PhotoMetadata`:
- `blocks` (`PhotoMetadataBlocks`), verbatim: the EXIF TIFF (maker notes
  and unknown tags included; only the IFD1 thumbnail is dropped), the XMP
  packet (padding trimmed), the Photoshop resources holding IPTC
  (thumbnail resources dropped), PNG text chunks and JPEG comments — from
  JPEG, PNG and WebP (`exif` / `iptc` base64, `xmp`, `texts`; ~5 KB for an
  iPhone photo, far more for a Lightroom XMP or a ComfyUI workflow);
- `summary` (`PhotoSummary`: `camera`, `captured` — a wall-clock
  `DateTime` + UTC offset —, `location`), parsed from the EXIF for display
  only. Nothing is ever written from it.

In memory the whole `PhotoMetadata` travels on a `DescribedImage`
(`PendingImage.image` → `expandPendingImages` → `sendMessage`); an
annotation's mask carries none. Once sent it is split
(`ChatLogic.buildUserMessage`): the block keeps a `PhotoMetadataRef`
(summary + `blocksId`), JSON in the message row; the blocks go to an
attachment of the same message, MIME type `PhotoMetadataBlocks.mimeType`,
written in the same transaction (one per message for images sharing them,
an annotated copy and its original). So `watchMessages`, which decodes the
JSON on every streaming emission, never carries them. That attachment is
not an image: `imageAttachmentIds` never lists it, `loadBytes` / `loadMany`
never return it (never drawn, never sent to the model); only
`loadPhotoMetadata` does, at "Save as…" (after the save location is chosen)
and "Annotate & reuse" — through `ImageExporter` and `imageReuseProvider`,
never from a widget (`application/images/stored_photo_metadata.dart`). No
schema bump: JSON column and the existing `attachments` table.
- A block's `aiOrigin` (`AiOrigin.editedPhoto` / `generated`, `null` for a
  photo, screenshot or tool result) says how a model made the image. Set
  once, when the block is written: `ChatLogic.generatedImageOrigin` decides
  it together with the inherited metadata. `ImageDelta.textToImage` is what
  the server says (`generation.mode`: `text_to_image` → generated,
  `reference_edit` → edited, absent → `null`); unsaid, the image is an edit
  whenever there is a reference. The references are the images of the last
  user turn, else the conversation's latest image (the server reuses it for
  "make it blue"); the first with metadata is inherited, so metadata
  follows a chain of edits. An edit is `editedPhoto` even without metadata
  (an edited screenshot); an edit of a text-to-image result is
  `editedPhoto` too.
- An inherited `PhotoMetadataRef` gets its own copy of the blocks
  (`IAttachmentRepository.copy`, an `INSERT … SELECT` in SQLite) bound to
  the streaming placeholder, once per turn and before the upsert that
  references it — the source's message may be deleted, a discarded
  placeholder takes its copy along (FK cascade). "Annotate & reuse" carries
  the metadata (loaded) and the `aiOrigin` to the new blocks.
- Earlier builds, read not written: blocks from b5e996e kept the blocks
  inline and the summary fields at the top level (`PhotoMetadataRef`
  reads both through `readValue`; `inlineBlocks` is used for save, reuse
  and inheritance, which then stores a proper attachment); their EXIF-shaped
  date (`2026:07:05 19:41:50`) still parses. Blocks from the very first
  build hold display fields only and are saved without metadata. Images a
  model made before `aiOrigin` existed get it from their message's role in
  `MessageRepository._withLegacyAiOrigin` — the one place the role still
  decides it.
- Nothing is written into stored bytes. "Save as…" is
  `ImageExporter.save`: `IImageIo.saveImage` asks for a location first and
  only then calls back for the file (`prepare`), so a cancelled dialog
  loads and copies nothing. Two global switches, `AppSettings.photoMetadata`
  (`PhotoMetadataExport`, right panel "Photo Metadata", shown whenever the
  model takes pictures — `acceptsImagesProvider` — since attached and
  annotated photos are saved too): keep the original metadata and mark
  generated images as AI, both on by default (the latter
  is `markGeneratedAsAi`; the first version's `markAiEdited: false` is
  ignored on load so the new default applies). The codec splices the
  blocks into a copy — JPEG APP1 / APP13 / COM, PNG `eXIf` / `iTXt` /
  `tEXt "Raw profile type 8bim"` — pixels untouched, every older EXIF /
  XMP / IPTC / text block of the file replaced. What describes the file
  rather than the photo stays the file's: orientation and pixel size are
  patched in place into the copied EXIF (and XMP `tiff:Orientation`); a
  file stored sideways with no EXIF to write gets one holding only its
  orientation (a constant template); the colour profile and any other
  segment or chunk (MPF, Apple `AROT`…) are the file's own and never
  brought from the photo. The AI mark sets `Iptc4xmpExt:DigitalSourceType`
  in the XMP, updating an existing declaration.
- macOS ImageIO reads no IPTC-IIM from a PNG (not even from its own
  conversions): the IIM-only fields are in the file, readable by exiftool,
  but Preview does not show them.
- Dates in tooltips follow the system's language (`photo_metadata_text`
  writes them with `localDate` / `localClock`; `intl` date formats loaded
  in `main` — and in `test/flutter_test_config.dart` for tests). The rest
  of the UI stays English.
- Small images reach the server untouched, EXIF included: stripping
  metadata on send is not done yet.

## Context budget

The chat/completions protocol is stateless: the whole conversation goes
out on every turn, and that part is not a choice. What *is* a choice is
what happens when it no longer fits — and letting the server decide is
the bad one. A server that overflows forgets alone, says nothing about
it, and can cut a tool call away from the result answering it.

`ContextBudget` (`application/chat/context_budget.dart`) is what one
request may carry; `trimHistory` is what the history loses to fit it.
`ChatSession._runPipeline` trims *before* loading image bytes, and loads
only `profile.imageIdsSent(history)`, so a picture the model will not see
is not read from disk either — every image of the history for a chat,
the one or two it works from for an Images API turn.

- **The window is the server's, read from the server.** The OpenAI API
  cannot carry one: no field sets it, and Ollama's `/v1` ignores
  `options.num_ctx` (checked on Ollama 0.40.17, which picks the window
  for the machine's memory: 32768 on 37 GiB of VRAM). A count made
  against any other number is wrong, so the app reads the window where
  the server publishes it (`server_context_length.dart`: Ollama's
  `/api/ps`, which lists a model once it is loaded). `ChatSession` reads
  it once per send, after the first answer and while the tools run, and
  weighs the rest of the send against it (`ContextBudget
  .withContextLength`) — the deps are resolved once per send, so nothing
  else would reach its tool rounds. It hands what it read to
  `ChatSessionDeps.onServerContextLength`, bound to that send's base URL
  and model, which `ModelCatalogNotifier.keepContextLength` keeps per
  base URL and model in `IModelCatalogStore`: the window holds at the
  next launch, before the model is loaded again. `/models` refreshes
  read it too; an image model is never asked. `contextLengthProvider`
  is the one source for the budget, the gauge, the panel and the export
  (`contextLengthReported`). The panel shows a reported window as text;
  a server that publishes windows but has not loaded the model yet
  (`contextLengthPublishedProvider`) gets "read once loaded"; only a
  server that publishes none leaves `AppSettings.contextLength`, typed
  in. There is no per-conversation window, and a `contextLength` an
  earlier build stored on a conversation is ignored.
- **The prompt gets the window less the answer**
  (`GenerationSettings.maxTokens`) less a tenth — the same buffer
  Roo-Code keeps, here absorbing the fact that nothing is measured.
- **Nothing is measured before sending, because there is nothing to
  ask.** The app talks to any OpenAI-compatible server: no tokenizer, no
  `count_tokens`; what a request took, the server says only after it
  (`usage`, which the gauge shows). `estimateMessageTokens` counts UTF-8
  bytes over four, and a picture by its size: one token per 32 × 32
  square (`imageTokens`), how Qwen's vision encoder sees it — a
  2048 × 1370 picture was measured at 2759 tokens on qwen3.8, where the
  flat 1024 counted before was a third of that. The size is read from
  the file's header when the block is made (`imageBlockOf`, the one way
  a block is made from bytes; `imageSizeOf` in core), so trimming still
  loads no bytes; a block written before counts as a 3:2 photo at the
  2048-pixel cap (`kUnsizedImageTokens`, a guess). Reasoning is *not*
  counted — it never reaches the wire, and counting it would trim a
  history that fits.
- **What the estimate cannot see is learnt from the server.** What goes
  out ahead of the history — the system prompt, and each tool's name,
  description and schema (the envelope is the codec's) — is estimated
  like the rest (`estimatePreludeTokens`, from the turn's
  `RequestContext`) and counted (`trimHistory(prelude:)`). Each turn
  records what the app estimated its request weighs
  (`GenerationStats.estimatedPromptTokens`, without the margin); set
  against what the server counted (`promptTokens`), the difference is
  what the estimate misses — the chat template, the tokenizer's ways —
  and the next request adds it (`missedByEstimate` → `margin:`): the last
  turn the same model answered at the same endpoint, passing over a turn
  the server counted below the estimate (too high, or cut by the server
  itself). That is the server's last count plus an estimate of what was
  added since; something large added since — a tool result, tools just
  enabled — is only estimated, and the buffer is there for it.
- **Images go before turns do.** One picture is worth thousands of tokens
  of conversation, so the image limit is applied first and only what
  still does not fit costs whole runs.
- **`imageHistoryLimit` is off by default** (`0` = every image travels;
  the field then reads "All"). `ContextBudget.imageLimit` is `null` for
  every image and `0` for none, which is what a model without vision
  gets (see "Model traits").
  Keeping only the last few is *not* a norm: the one documented
  precedent is Anthropic's computer-use demo, which keeps three because
  "images are screenshots that are of diminishing value as the
  conversation progresses". That holds for an agent watching a screen
  and not for a conversation about three photographs, so the user says
  which they are having ("Images Kept" in the right panel).
- **Runs are dropped oldest first and the last one always stays**, even
  when it alone is over budget — sending it is the only way to find out
  what the server makes of it.
- **A trim is never silent.** `GenerationStats.droppedRuns` /
  `droppedImages` record it with everything else the turn was produced
  with, so the export says what the request did *not* carry. Stored
  messages are never rewritten: the trim shapes the request, not the
  history.

## Message stats and export

Everything measured while a message is produced is stored with it, once,
in `messages.stats` (`MessageStats`, JSON) — never recomputed, so a turn's
numbers survive restarts and later settings changes.

- `GenerationStats` (assistant turn): model and endpoint as the
  `ILlmService` sends them (`llm.model` / `llm.endpoint`), the sampling
  parameters or image options actually sent (from the `RequestProfile`
  as `forTurn` resolved it — the seed drawn for an Images API turn
  included), kept verbatim as maps so a later build's settings never
  rewrite them, `imageApi` (how an image model was asked),
  `requestContextId`, retry number, `startedAt` (UTC, ms), `durationMs`,
  `firstTokenMs`, `firstAnswerMs` (first non-reasoning output),
  `fragments`, `promptTokens` / `completionTokens` (`null` without
  `usage`), `estimatedPromptTokens` (what the budget counted before
  sending), `outcome` (`completed` / `cancelled` / `failed` +
  `error` / `interrupted`), and `server`: what the server said besides the
  deltas, verbatim (`usage` with details, `finish_reason`, llama.cpp
  `timings`, the envelope of the first chunk). Derived values
  (`generationMs`, `reasoningMs`, `outputTokensPerSecond`,
  `finishReason`) are getters in `GenerationStatsX`, never stored.
- `GenerationRecorder` (application) measures a turn from the moment the
  request is sent; the `StreamingPersister` writes its `snapshot()` on
  every placeholder upsert (outcome `interrupted`, what stays after a
  crash) and closes it in `commit()` / `commitPartial(outcome)`. The
  message's `completionTokens` / `durationMs` columns mirror it — also for
  a stopped or failed turn — and are what every reader uses.
- `ServerReport` is the stream event behind `server`: `LlmService` emits
  the first chunk's envelope once, then only chunks that say something
  beyond their deltas; `null` values are skipped.
- `RequestContext` (`request_contexts`, `IConversationRepository`): the
  system prompt as sent (`ChatSessionDeps.mergedSystemPrompt`, MCP
  instructions included) and the definitions of the tools offered (icons
  stripped). The row id is the fingerprint of its content (sha256) and
  the primary key is `(conversation_id, id)`, so storing the same context
  again stores nothing and returns the same id — no session state, no
  duplicates after a restart. An image request carries neither, so it
  records none.
- `ToolCallStats` (tool result): `startedAt`, `durationMs` of the MCP
  call (also in the message's `durationMs`), server id and name. The
  result's `rawResponse` is the server's whole answer —
  `structuredContent`, `_meta`, per-item annotations, unknown fields
  (`McpToolResult.extra`, `McpContent.raw`) — with image bytes replaced
  by `"attachment:<attachmentId>"`.
- A tool call is never lost: `StreamAccumulator.toolCalls` is a list in
  arrival order (the server's `index` only maps to the call it
  continues), a call the server gave no id gets one
  (`ToolCallAccumulator.callId`), and a fragment carrying another id than
  the call at its index starts a new call. Each result is written as soon
  as its call returns — a turn whose calls are not all answered is then
  left out of later requests (`OpenAiCodec` skips it with its results,
  like one whose arguments never parsed).
- The stats line under a reply is a row of icons, not words
  (`_Stat` in `message_bubble.dart`): ↑ what the request carried
  (`Message.promptTokens`, the whole context — `null` without a `usage`
  report, and the arrow is then left out), ↓ what came back, ⚖ what the
  message weighs, the duration, the speed, then Σ tokens and Σ time for
  the run, the outcome when it is not `completed`, and the clock. Every
  figure carries its unit (`tok`, `KB`, `s`); the tooltip spells every
  one of them out in words — it is the legend for the icons — and ends
  with what the run weighs when there is more than this turn in it.
- **A weight is shown where a picture makes it mean something**, and
  nowhere else: what a text message weighs is what its tokens already
  say. `Message.contentBytes` (`MessageContentX`, with `hasImages`) is
  the images as stored plus the text as UTF-8 — counted, never encoded,
  because it runs while a reply streams. It appears in a reply's stats
  line, under a user message that carries an image, and in the header of
  a tool result that returned one (`ExpandableBlock.trailing`): a
  screenshot is most of what a conversation weighs and nothing else said
  so. Every picture carries it too, over its top left corner
  (`_WeightBadge`, the loaded bytes rather than the recorded
  `byteSize`) — always drawn, not on hover, because that is where the
  question is asked; its tooltip adds the size in pixels and the format.
- `measure_text.dart` (`presentation/ui/widgets`) is the one place a
  measure is written short: `formatTokens` (`25.2K`, the context gauge
  uses it too), `formatBytes` (`823 KB`, base 1000 like the Finder — a
  weight is bytes; bits measure a rate, which this is not) and
  `formatSeconds`.
- That line ends with **when it was generated**
  (`Message.generatedAt`: `GenerationStats.startedAt`, else the row's
  `createdAt`), in the computer's time zone and the system's language:
  the clock alone for today, the day added earlier this year, the year
  too before that; the tooltip opens with the whole moment.
  `presentation/ui/widgets/local_time_text.dart` is the one place a date
  is written — `systemLocaleOf` (the platform locale, since
  `Localizations.localeOf` is always English), `intlLocale`, and the
  `DateFormat`s themselves, built once per locale because this line is
  rebuilt on every streaming tick. The photo metadata dates go through
  it too.
- `Message.tokensPerSecond` (`MessageMeasuresX`, next to
  `MessageContentX`)
  is the one speed shown and exported: `outputTokensPerSecond` (tokens
  over the time after the first token) when stats exist,
  `overallTokensPerSecond` for older replies. The bubble's tooltip shows
  the recorded details. `totalsOf` (`application/conversations/
  conversation_runs.dart`) is the one place these sums are written: the
  export's per-run totals and the Σ under a reply
  (`cumulativeRunTotals`, the same fold stopped at each turn) are one
  arithmetic, not two copies of it. Σ ↑ counts the context every turn
  resent — what the run cost, not what its last request carried.
  The exact figures stay in the tooltip.

Export: "Export (JSON)" in a conversation's menu (left sidebar) →
`ConversationController.export` → `ConversationExporter` → `IFileSaver`
(`DesktopFileSaver`, which `DesktopImageIo.saveImage` also goes
through). The history is loaded only once a location is chosen and
encoded straight to UTF-8. `buildConversationExport` (pure) writes every
message and block as stored (`toJson`, with the times in UTC,
`runtimeType` renamed `type`, a tool result's `rawResponse` decoded and
an image's bytes as `base64`), each message's `derived` values, a
`summary` (totals, outcomes, per model: turns, tokens, decoding speed,
time to first token), `runs` (one per user message: turns, tool calls,
Σ, tool time, wall clock), the `requestContexts` its turns reference, the
current settings, and a `guide` explaining the app, the tool loop, what
the model is actually sent (keep it in step with
`OpenAiCodec.buildMessages`) and how to read the file — which is meant
for someone, or some model, that knows nothing of SpecterChat. Auto-correction messages are
flagged (`autoCorrection`). Never exported: the API key and MCP server
headers. Messages written before v9 have no stats: only their token count
and duration.

## Image models

The server list (`GET /models`) is parsed into `ModelInfo` by
`OpenAiCodec.parseModelInfo`. The OpenAI list says nothing about what a
model makes (a `capabilities` field is only a proposal,
openai-openapi#537), so an entry is an image model when its server says
so in one of the ways servers do, most specific first:
- `generation.kind == "image"` (Pictor): an `ImageModelInfo` with
  backend, device, `capabilities` (`fixed_steps` → `fixedSteps`: a
  distilled model's baked-in schedule), `defaults` (the choices with
  built-in fallbacks, a default the server does not give `null`) and
  `recommended` (`ImageRecommendations`: the authors' steps, guidance and
  base size; its native `sizes` stay the server's business);
- `"image"` in a `capabilities` list (mlx-serve; its `vision` is an LLM
  that reads images).

Anything else is a text LLM — also what a server that says nothing gets
(Ollama, vLLM, api.openai.com). Never guess from the name, never probe:
mlx-serve loads a model before it validates the request. The signal that
matched also sets `ImageModelInfo.api` (`ImageApi`): how the model is
asked — `chatGeneration` (Pictor) or `imagesEndpoint` (OpenAI Images API,
mlx-serve).

`"image"` in `architecture.output_modalities` (OpenRouter) is left alone
on purpose. Such a model is a chat LLM that can also draw: it keeps its
system prompt, tools and sampling, and is asked for pictures with
`modalities: ["image", "text"]` (the `images[]` it answers with are
already read). Until that request is written it stays the text LLM it
is — calling it an image model takes all of that away and sends it a
Pictor body. When it is written, it is a flag on the text profile, not a
third `ImageApi`.

An Images API model publishes nothing per
model, so it is offered everything the API takes (edit, transparency)
with no default: a field the model cannot honour is a 400 that names it,
shown as the turn's error.
`ModelCatalogNotifier.refresh()` runs the fetch (startup, base URL / key
change debounced behind the typing, refresh button — not on model
selection) and merges the image entries into `IModelCatalogStore`
(`SharedPreferencesModelCatalogStore`, its own key);
`selectedImageModelProvider` reads that cache — so the panel is right at
startup, before any fetch.

Settings: `ImageSettings` (all fields nullable = server default) lives in
`AppSettings.image` (global default) and `ConversationSettings.image`
(override), merged by `EffectiveSettings.image`; same optimistic-mirror +
debounced write as `generation`. The panel writes plain values and
`ImageSettings.normalised(defaults)` folds anything equal to the server
default back to `null` in one place, so `isDefault` / Reset and the request
payload stay honest. A default the server does not give (`ImageDefaults.steps`
/ `guidance` `null`, an Images API model's) folds nothing, and the panel
shows an empty "server default" field instead of a slider set to a guess.
What the model decides alone or cannot do is not sent:
`ImageSettings.sentTo(model)` (in `requestProfileProvider`) drops the
steps of a `fixedSteps` model and the Chat mode of a model that only
draws, so the turn's stats do not record what never applied — the
setting itself is kept for the next model. No schema bump: the
conversation column is JSON.

Request: `requestProfileProvider` yields an `ImageRequestProfile` for an
image model; `OpenAiCodec.requestBody` then emits
`{model, messages, stream, generation: {...}}` only —
`imageOptionsToApi` gives the overridden fields in snake_case (`mode`
`auto` is omitted); sampling parameters, the system message and tools are
left out. A `TextRequestProfile` is the usual body.

An `imagesEndpoint` model is asked at `/images/generations`
(`OpenAiCodec.imagesRequestBody`, mlx-serve's fields). The API reads no
conversation and decides nothing — a request with an image is an edit,
one without is a new picture — so the client says which, and the mode is
how (`ImageRequestProfile.sourceImagesOf`, the one rule for what is
loaded, what is sent and, through `ImageDelta.textToImage`, what the
result is):
- **Auto** edits the images attached to the last message
  (`attachedImagesOf`) and draws a new picture when there are none,
  whatever the conversation holds. That is how both norms read it: the
  Images API takes its images explicitly, and Pictor's protocol says "an
  attached image means edit; none means generate". Falling back on the
  latest picture here made every later prompt an edit of the first one.
- **Edit** falls back on the conversation's latest picture
  (`referenceImagesOf`) — "now make it blue". With nothing to edit it is
  refused rather than drawn from scratch.
- **Generate** sends none.

The prompt is the last user turn's text. A turn that cannot be asked — no
text, Edit with no image — throws `UnsendableImageRequest`, shown as the
turn's error with nothing sent. The first image goes as `image` with
`mode: "edit"`, the rest as `ref_images`. The seed is drawn per turn by
the session when unset (`RequestProfile.forTurn`; mlx-serve's own default
is a fixed 42), which is why the turn's stats hold the seed that made
the picture. `size` is `"WxH"` from base size and ratio, and left out of
an edit without a ratio: the server then matches the reference's shape
(checked on mlx-serve 26.10.1).

The answer is SSE: `progress` → `ProgressDelta` (`total: 0` =
indeterminate, a field of another type left out), `error` →
`StreamError`, and the closing event → `ImageDelta` per picture +
`ServerReport` of the rest. `OpenAiCodec.imagesResponseData` reads the
pictures from `data[]` (`b64_json`, type sniffed, or `url`) or from the
event itself (OpenAI's `image_generation.completed`; a `…partial_image`
is a preview and skipped); the keys holding them never go into the
report. A body that is not SSE is read as the whole answer, with a
30-minute receive timeout instead of the client's five: a server that
does not stream is silent until the picture is drawn. **An answer
without a picture is a `StreamError`**, not an empty reply — an empty
`data`, a format the app does not read, a page that is not the API.

UI: `SettingsPanel` shows `ImageSettingsSection` instead of Generation /
Context Length / System Prompt / MCP Servers for an image model (the
server ignores all of those); API Connection, Photo Metadata and About
stay. Controls:
Mode (Edit greyed when `capabilities.referenceEdit` is false, Chat when
the model cannot answer in words — `ImageModelInfo.canChat`), Aspect
ratio, Size (filtered by `maxSide`), Steps (the fixed count as text
for a `fixedSteps` model), Seed, Guidance + Negative
prompt, Transparent background (greyed without `rgba`), Reset. The
authors' settings are marked: "Steps · 40 recommended", "Guidance · 1.0
recommended", and "· recommended" on the size (offered even when the
server's base sizes leave it out).

A number that may be left unset — Seed, and Steps / Guidance when the
server gives no default — is one widget, `OptionalNumberField`
(`widgets/settings_fields.dart`, which Images Kept uses too). Text
that is no value sets nothing and says so (error state), and the field
goes back to the value actually set when it is left: what it shows at
rest is what is sent. For a model that publishes no range the panel
checks none (any step count ≥ 1, any guidance ≥ 0): the limits are the
server's to refuse by name, not the panel's to guess.

The server runs a single backend (Qwen's native diffusers pipeline) and
does not rewrite prompts: there is no img2img strength, edit method,
backend picker or prompt-rewriting switch. Unknown keys in `generation`
(older servers, e.g. `pool`, `img2img`, `brain`) and in persisted
`ImageSettings` JSON (`strength`, `enhance`, `editMode`, `backend`) are
ignored on load.

## Model traits

What a text model reads and calls — `ModelTraits`: `vision` (the
conversation's pictures are sent to it) and `tools` (the MCP servers'
tools are offered) — decides what the panel shows and what a request
carries. The OpenAI API does not say it, and the app asks nothing else:
no Ollama `/api/show`, no probing request.

- **Read from the `/models` entry when the server puts it there**
  (`OpenAiCodec.parseModelInfo` → `ModelInfo.traits`): a `capabilities`
  list (mlx-serve: `vision`, `tool_use`) names everything the model does,
  so what it leaves out it cannot do; OpenRouter says it in
  `architecture.input_modalities` and `supported_parameters`. Ollama,
  LM Studio, vLLM and api.openai.com list ids only (checked on Ollama
  0.40.17). What a server said is kept like the image descriptions
  (`ModelCatalog.traits`, persisted under `model_catalog.traits`): a
  launch, a refresh or a server down for a moment does not take it back,
  and an id listed again saying nothing is forgotten.
- **Otherwise the user says it**, per model id
  (`ApiSettings.modelTraits`, "Capabilities" under Model in the right
  panel, `SettingsNotifier.declareModelTraits`). What the server reports
  is shown and cannot be changed, like a reported window.
- **What nobody says is there** (`EffectiveTraits`: reported, else
  declared, else `true`): hiding what a model can do would lose it
  without a word; offering what it cannot do gets an error from its
  server. So a server that says nothing gets today's panel.
- **Without vision**: no "Images Kept", no "Photo Metadata", no attach
  button. The composer refuses pictures in `ComposerNotifier` alone,
  through
  `acceptsImagesProvider`: `attach` (dialog, drop, paste, "Annotate &
  reuse") returns `ImagesNotRead` before the file is read — it takes the
  lazy `ImageFileSource` —, and `take` leaves a draft whose images were
  attached before the switch in place (`null`); `ChatComposer` turns both
  into a snackbar. A paste reads the clipboard's text first, its image
  only when there is no text. A request carries no picture
  (`ContextBudget.imageLimit: 0`, counted in `droppedImages`).
- **Without tools**: no "MCP Servers" section, and no active server
  (`activeMcpServersProvider` is empty): a request is offered no tool,
  its system prompt holds no MCP instructions, and the tool executor
  routes nothing.
- **Image models are not declared.** Every server that makes pictures
  the way the app asks for them says so itself (Pictor, mlx-serve), and
  Ollama does not serve the Images API (`/v1/images/generations` is a
  404 on 0.40.17): a model taken for an image model by mistake would
  fail every turn.

## Key Architecture Decisions
- OpenAI-compatible API only — no Anthropic/Claude API, nothing specific
  to one server for chatting (not Ollama's native API). The wire format
  is confined to `infrastructure/llm/openai_codec.dart`; `ILlmService`
  takes domain `Message`s. The one thing read beside it is the context
  window (`server_context_length.dart`), which the API cannot carry;
  what a model reads and calls comes from the `/models` list or from
  the user ("Model traits")
- Sampling is the OpenAI API's fields only (`GenerationSettings`): no
  top_k, min_p or repeat_penalty. Ollama's `/v1` ignores them (checked on
  0.40.17: top_k 1 and min_p 0.99 leave sampling free, repeat_penalty 100
  changes nothing, while top_p and the frequency and presence penalties
  apply), and every server sets them its own way; the panel says they are
  set on the server
- Reasoning is the OpenAI API's `reasoning_effort` and nothing else
  (`GenerationSettings.reasoningEffort`, "Reasoning" under Generation): no
  `chat_template_kwargs`, `enable_thinking` or Ollama `think`. `null`, the
  default, sends nothing, so each model reasons at its own default level —
  any one value would override some model's (Muse Glimmer 1.5 defaults to
  `xhigh`, Qwen 4 to `high`, the API to `medium`). `none` is "Off"; a
  model that cannot stop gets its lowest level from Ollama (checked on
  0.40.25 with Muse Glimmer 1.5: `none` reasons exactly like `low`, an
  unknown value like no field). Qwen 4 can stop (its card's `off`)
- The models the app is built and tested with, and whose recommendations
  set the defaults (temperature 1.0, top-p 0.95 for reasoning):
  [Muse Glimmer 1.5 30B](https://huggingface.co/meta-models/Muse-Glimmer-1.5-30B)
  and [Qwen 4 35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B)
- MCP via Streamable HTTP transport only (no stdio)
- Image handling is critical: MCP ImageContent must be displayed AND
  forwarded to the model as base64 image_url content blocks
- Dark theme by default
- All state in Riverpod providers, persistence via Drift/SQLite
- Lints: `analysis_options.yaml` enables strict casts/inference/raw types
  and a broad rule set; `flutter analyze` must stay at zero issues. The
  vendored MCP transport is the only file with `ignore_for_file`; the
  `deprecated_member_use` ignores (the bridge and its test) are temporary
