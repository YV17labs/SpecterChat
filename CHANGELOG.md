# Changelog

All notable changes to SpecterChat are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
While the version is below `1.0.0`, the **minor** number carries breaking
changes.

> Versions before `0.5.0` were reconstructed from the git history: they were
> `pubspec.yaml` bumps, not published releases. Only `v0.2.0` was ever tagged,
> and no binaries were distributed before `0.5.0`. Dates are the dates of the
> version bump.

## [Unreleased]

## [0.9.0] - 2026-12-20

Requests now fit the window the server really runs the model with, the
panel shows only what the selected model can use, and how much a model
reasons is yours to choose. Built and tested with
[Muse Glimmer 1.5 30B](https://huggingface.co/meta-models/Muse-Glimmer-1.5-30B)
and [Qwen 4 35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B). No
database change: chat history and settings are read as-is, and going back
to 0.8.1 keeps them too — Top-K, Min-P and Repeat Penalty then come back at
their defaults, and the reasoning level and the models' capabilities are
ignored.

### Added

- **Choose how much a model reasons.** "Reasoning", under Generation,
  leaves each model at its own default — Muse Glimmer 1.5 reasons at
  `xhigh`, Qwen 4 at `high` — or sets Off, Minimal, Low, Medium, High,
  Extra high or Max, globally or for one conversation. It is the OpenAI
  API's `reasoning_effort`, and nothing is sent until you choose: no
  single level suits every model. Off stops a model that can stop, such
  as Qwen 4; one that cannot, such as Muse Glimmer 1.5, reasons at its
  lowest level instead. Each reply records the level it was asked for.
- **What a model reads and calls.** "Capabilities", under Model, says
  whether the selected model reads images and calls tools. A server that
  says so in its model list (mlx-serve, OpenRouter) sets them; for one
  that does not (Ollama, LM Studio), you do, once per model. A model that
  reads no images gets no attach button, no "Images Kept" and no picture
  in its requests; one that calls no tools gets no MCP section and is
  offered no tool. Until you say otherwise, a model is taken to do both,
  as before.
- **The context window is read from the server.** With Ollama, the panel
  shows the window the model actually runs with — Ollama picks it for the
  machine's memory — once the model is loaded, and keeps it for the next
  launch. Every count, the gauge and the export are made against it. For
  a server that does not publish its window, you still type it in.
- **Photo Metadata for every model that takes pictures**, not only image
  models: "Save as…" keeps a photo's metadata, or marks it as AI-made, on
  the photos you attach to a model that reads images and on their
  annotated copies too.

### Changed

- **New default sampling: temperature 1.0 and top-p 0.95** (were 0.7 and
  1.0), what both Muse Glimmer 1.5 and Qwen 4 recommend for reasoning.
  Only a fresh install gets them: saved settings keep their values.
- **A fresh install looks for Ollama** (`http://localhost:11434/v1`)
  instead of LM Studio. An install already pointed somewhere stays there.
- **What a request may carry is weighed more closely**, so a long
  conversation is trimmed by the app, whole exchanges at a time, rather
  than cut by the server without a word. A picture now counts by its size
  (a 2048 × 1370 screenshot weighs about 2,750 tokens, not 1,024), the
  system prompt and the MCP tools' definitions are counted, and what the
  server's own count showed the estimate missed is added to the next
  request.
- **The context window is no longer set per conversation**: it is the
  server's. One set on a conversation by an earlier version is ignored.
- **The sampling parameters a reply was generated with are kept exactly
  as they were sent**, so a setting removed since still shows on the
  replies that used it.
- **Building from source takes Flutter 3.50 or later**, the latest stable
  release: the release workflow and the DevContainer now take it rather
  than a pinned version. On macOS, `brew install --cask flutter`.
  CocoaPods is no longer needed there — the plugins are Swift packages,
  which Flutter resolves during the build; an old `macos/Pods` folder can
  be deleted. On Linux, `libx11-dev` and `libxi-dev` are needed by the
  window plugin, and `libsqlite3-dev` no longer is: SQLite ships with the
  app. The README lists each platform's requirements, Windows' Developer
  Mode included.

### Removed

- **Top-K, Min-P and Repeat Penalty.** They are not part of the OpenAI
  API, Ollama ignores all three, and every server sets them its own way:
  the panel now says they are set on the server, and requests no longer
  carry them. If you had set them for vLLM or the llama.cpp server, set
  them there.

### Fixed

- **Settings are loaded before the window opens.** After a restart, the
  panel showed the defaults until a conversation was opened; on a fresh
  install, the first thing typed into a field could be wiped; and the
  first model list was asked of the default server rather than yours.

## [0.8.1] - 2026-11-19

Image models served by mlx-serve, and links that open. No database change:
settings and chat history are read as-is, and going back to 0.8.0 keeps
them too. Drawing through mlx-serve was checked on mlx-serve 26.10.1;
Pictor servers and text-LLM servers are unaffected.

### Added

- **Links in a conversation open in the browser.** Clicking a link in a
  reply, a message or a tool result's text — a Markdown link or a bare
  address — opens it in the default browser, and an e-mail address in the mail
  client. Only web and mail links are followed: a link to a file on this
  computer, or to another application, does nothing, since the model or
  an MCP server wrote it.
- **Image models served by mlx-serve.** A model the server lists as
  making images now gets the Image settings, not only Pictor's, and an
  mlx-serve one (Qwen-Image 2.1 and the like) draws through the OpenAI
  Images API, with the progress bar while it works. The last message is
  the prompt. Attach an image and it is edited; attach none and a new
  picture is drawn, whatever was drawn before. To rework the latest
  picture without attaching it — "now make it blue" — set the mode to
  Edit; the result keeps the picture's shape. A setting the server gives
  no default for (steps, guidance) is an empty field rather than a
  guessed value, and a setting the model cannot honour is refused by
  name. The seed of each picture is recorded with it, also when it was
  drawn at random, and a server that answers without a picture is an
  error rather than an empty reply.
- **The model authors' settings, marked.** With Pictor, the panel marks
  what the model's authors recommend next to Steps, Guidance and the size
  ("Steps · 40 recommended"). A model that runs a fixed number of steps
  (Qwen-Image-2.1-Turbo: 8) shows that number instead of a slider it
  would ignore, and is no longer sent a step count it does not run.

### Security

- **The API key stays with the API server.** A picture the server
  answers with as an address on another host — a CDN, a storage bucket —
  is now fetched without the key. It used to go out with every request,
  whatever host the address named.

## [0.8.0] - 2026-09-23

Everything a reply cost is now recorded with it and kept, and a conversation
can be exported as one JSON file — meant to be handed to a person, or to a
model, that knows nothing of SpecterChat. And what a request carries when
the conversation no longer fits the context window is now decided here,
rather than left to the server.

> **The database schema changed (v10).** Updating from any released version
> (0.5.0 to 0.7.3, all on schema v8) keeps your conversations, and the
> database is copied before it is touched. But opening that database again
> with a build older than this one **erases it**: those builds recreate
> their tables whenever the schema version differs, in either direction.
> Update the installed app rather than running both, and keep the copy this
> version leaves beside it.

### Added

- **Export a conversation as JSON.** "Export (JSON)" in a conversation's
  menu, in the left sidebar, asks where to save and writes everything:
  every message with its reasoning, the tool calls with the arguments the
  model wrote, the tool results with the server's whole answer, the images
  as base64 (screenshots included), what each reply was generated with and
  measured at, totals per model, one entry per exchange, the current
  settings, and a guide explaining the app and what the model is actually
  sent. The API key and the MCP servers' headers are never exported.
- **Each reply records what it was generated with and what was measured**,
  once and for good: the model and the server it went to, the sampling
  parameters (or the image options), the prompt and output token counts,
  the time before the first token, the reasoning time, the total duration,
  how the turn ended — finished, stopped, failed, or cut short by a crash —
  and what the server reported alongside its answer (`finish_reason`, usage
  details, llama.cpp timings). Kept in the database, so the numbers survive
  a restart and later settings changes.
- **The exact context of each request is recorded**: the system prompt as
  sent, the MCP servers' instructions included, and the definition of every
  tool offered. Stored once and reused while nothing changes, so it costs
  almost nothing.
- **Tool results keep the server's whole answer**, not just its text and
  images: structured results, `_meta`, per-item annotations and fields this
  version does not know about. Image bytes stay in their attachment, and the
  answer refers to them.
- **Each tool call records how long it took and which server ran it.**
- **The line under a reply says what the exchange weighed**: the tokens the
  request carried (↑ — the whole conversation, not just your last message),
  the tokens that came back (↓), and, when several turns answered you, the
  totals since your message (Σ) on the tokens as on the time.
- **What a picture weighs is now shown**, in kilobytes: on the picture
  itself, at its top left corner, under the message you sent it with, in
  the line under a reply that returned one, and in the header of a tool
  result that took a screenshot — the last one without unfolding it. Token counts say
  nothing about the size of an image, and an image is most of what a
  conversation weighs.
- **Hovering the line under a reply** spells every figure out in words and
  shows the detail: model, server, tokens sent and received, time to the
  first token, reasoning time, output speed, the reason the model stopped,
  and what the whole exchange has cost so far.
- **"Images Kept"**, in the right panel, says how many of the conversation's
  images travel with each request — globally or for one conversation. It is
  off by default: every image you sent goes out on every turn. Keeping only
  the last few makes sense for screenshots, which lose their value as the
  conversation moves on, and not for a conversation about three
  photographs, so you are the one who says which you are having. What is
  left out of a request is never removed from the conversation.

### Changed

- **The speed shown under a reply is now the generation speed**, measured
  from the first token, so reading a long prompt no longer drags it down.
  Expect higher numbers than before on conversations with a large context.
- **A stopped or failed reply keeps its duration** and says so, instead of
  showing nothing.
- **The line under a reply reads as small icons rather than words** —
  sent, received, weight, duration, speed, totals, time of day — so a
  longer line stays legible under the message. Every figure carries its
  unit.
- **Upgrading the database keeps your conversations.** Until now, every
  schema change wiped the history; from this version on, each change is an
  incremental step, and every version ever released is on the same starting
  schema, so nobody loses anything on update.
- **The database is copied before it is migrated**, next to itself
  (`specter.db.v8.backup`), once per schema it comes from. Delete it when
  you are satisfied the update went well.
- **A database written by a newer version is left alone.** Instead of
  rewriting what it does not understand, the app sets it aside
  (`specter.db.v11.newer`) and starts a new one, so going back to an older
  version can no longer destroy a history.
- **The conversation is trimmed to fit the context window before it is
  sent.** The whole conversation goes out on every turn — the protocol
  keeps nothing between requests — and until now, what happened when it no
  longer fitted was the server's business: a server that overflows forgets
  on its own, says nothing about it, and can cut a tool call away from the
  result answering it. The app now decides. A request carries the context
  length you set, less the room reserved for the answer, less a tenth.
  Images are left out first, one being worth a thousand tokens of the
  conversation that would be dropped to make room for it; what still does
  not fit costs whole exchanges, the oldest ones first. The exchange you
  are waiting on always travels, even when it is over the window on its
  own — sending it is the only way to find out what the server makes of
  it — and nothing is ever cut inside an exchange, so a tool call is never
  separated from its result.
- **What a request left out is recorded with the reply** and written in the
  export (`stats.droppedRuns`, `stats.droppedImages`), so a short answer
  can be explained afterwards. The conversation itself is never rewritten:
  a trim shapes the request, not your history.

### Fixed

- **A tool call the server sends without an identifier is no longer
  dropped**, and two calls the server numbers alike are no longer merged
  into one — the first was lost.
- **Each tool result is written as soon as its call returns**, instead of
  waiting for every tool of the turn: closing or losing the app no longer
  drops the results already obtained.
- **A reply whose tool calls were not all answered is no longer sent back to
  the server**, which rejected the whole request and blocked the
  conversation.
- **A generated image is no longer sent back on the model's own turn.** The
  OpenAI schema accepts an image only on a message you send, so a strict
  server refused the whole request and the conversation could not go on.
  The image now follows the turn that produced it in a message of its own —
  after the tool results, when that turn called tools — and "now make it
  blue" still edits it. Image servers keep the previous shape, which their
  protocol asks for.
- **The images of a turn that also called tools are no longer lost.** That
  path never looked at them, so a model that generated a picture and called
  a tool in the same turn could not edit the picture afterwards.

## [0.7.3] - 2026-09-21

Photos keep their metadata through image edits. Everything happens in the
app: the server plays no part and needs no update. Images attached before
this version carry no metadata; attach the photo again to use the feature.

### Added

- **Edited photos keep their metadata when saved.** When you attach a
  photo, everything its file carries is kept with it, verbatim: camera and
  lens, exposure, date taken, GPS position, the rest of the EXIF (maker
  notes and unknown tags included), XMP in any namespace, IPTC, comments
  and PNG text. Every image the model makes from that photo inherits it,
  through any number of edits ("make it blue", then "add a hat"), and
  "Save as…" writes it into the saved file without re-encoding the pixels.
  What describes the file rather than the photo stays the saved file's
  own: orientation, pixel size and colour profile. The old embedded
  thumbnail, a small copy of the original picture, is dropped. An image
  generated from the prompt alone inherits nothing.
- **A "Photo Metadata" section in the settings panel**, with two global
  switches, both on by default:
  - **Keep the original metadata.** Off, saved images carry none.
  - **Mark generated images as AI.** Writes the IPTC "digital source type"
    that photo apps read to flag AI images. When the photo already declares
    one (Apple Photos does after Clean Up), it is updated rather than
    duplicated.
- **Each image records how the model made it**, when the model returns it:
  edited from a picture you sent (a photo, a screenshot, an earlier
  result) or drawn from the prompt alone. The AI mark declares exactly
  that, "edited" or "generated", even for an edited screenshot that
  carries no metadata. A result you annotate and send again keeps it.
  Images generated before this version are marked from where they appear
  in the conversation.
- **You can see what a photo carries.**
  - Thumbnails in the composer get a camera badge.
  - On hover, images in the conversation show the camera model; its tooltip
    adds exposure, date and place, the date in your system's language
    ("5 juil. 2026, 19:41" on a Mac set to French). The rest of the app
    stays in English.
  - After "Save as…", a message says whether the original metadata and the
    AI mark went into the file.

### Changed

- **"Annotate & reuse" carries the image's metadata** to the new draft, so
  an edit of an edit still has the original photo's metadata.
- **"Save as…" asks where first**, then prepares the file: cancelling the
  dialog costs nothing.
- **Metadata stays out of the way of the chat.** A message keeps only what
  is shown (camera, date, place); the metadata itself is stored beside the
  image and read only to save or reuse it, so a large XMP from Lightroom
  or a ComfyUI workflow embedded in a PNG does not slow the conversation
  down. Each image made from a photo has its own copy, so deleting a
  message never takes another image's metadata with it. No schema change:
  the chat history is kept.
- **Metadata handling is a domain contract** (`IPhotoMetadataCodec`) with a
  pure-Dart implementation: same behaviour on macOS, Windows and Linux.
  Dates are formatted with `intl` (new dependency, date formats only).
  Test suite grew from 406 to 467.

### Known limitations

- Metadata is written into PNG and JPEG files. WebP and GIF are saved as
  they are.
- In a saved PNG, IPTC fields that have no XMP equivalent (IPTC date and
  time created, for instance) are in the file but not shown by macOS
  Preview, which reads no IPTC from PNG files; exiftool shows them.
- "Copy image" carries no metadata: the macOS clipboard keeps only the
  pixels. Pasting a photo into the composer loses its metadata for the same
  reason; attach it with the paperclip or by drag-and-drop instead.
- Photos no larger than 2048 px on a side are still sent to the server
  untouched, their EXIF (GPS included) with them. Removing it on send is
  not done yet.

## [0.7.2] - 2026-09-20

Image generation and local image editing, on top of the text chat. Needs a
**Pictor ≥ 0.3.0** server for the image features; text-LLM servers are
unaffected. Existing settings and chat history are read as-is.

### Added

- **Image generation with a Pictor server.** Pick an image model in the
  model list (they are marked with an icon) and the settings panel swaps the
  text-LLM sections for an **Image** section: mode (auto / generate / edit /
  chat), aspect ratio, size, steps, seed (with a dice for a random one),
  guidance, negative prompt, transparent background — each greyed out when
  the backend cannot do it, each overridable per conversation with a reset.
  The bubble shows the server's progress bar ("generating 12/40") instead of
  the typing dots; the result is stored like any attachment and displayed
  inline. A generated image is re-sent on the next turn, so "now make it
  blue" edits it.
- **Images go into messages.** Attach with the paperclip (native file
  dialog), drop files anywhere on the chat panel, or Cmd/Ctrl+V an image
  from the clipboard. PNG, JPEG, WebP and GIF are recognised by content, not
  extension; anything larger than 2048 px on a side is downscaled first; up
  to 10 images per message, shown as a thumbnail strip before sending. A
  message may be an image with no text.
- **An annotation editor for local edits.** Open any pending image (or hit
  "Annotate & reuse" on an image already in the conversation) and draw the
  region to change: pen, ellipse or rectangle in one of five colours and
  three widths, a mask brush, an eraser, undo / redo (⌘Z / ⇧⌘Z) and a mask
  preview. On send the annotated copy goes to the model, optionally with a
  black-and-white mask and the untouched original; an empty composer is
  pre-filled with "In the red area: …" naming the colours used. The
  original is never modified — the editor reopens on it.
- **Images in the conversation gain "Save as…" and "Copy"** on hover, next
  to the new annotate action.
- **The app remembers which models are image models** between launches, so
  the Image section is right at startup, before the model list has been
  fetched.

### Changed

- **Protocol 0.3.0.** The image extension object is named `generation` in
  requests and in the model list (it was `specterforge`); a server that
  still tags its models with the old key is recognised, but image options
  are only honoured by Pictor ≥ 0.3.0.
- **Fewer round-trips to the server.** The model list is fetched at
  startup, when the base URL or API key change (once you stop typing) and
  on refresh — no longer every time a model is picked or a slider moves.
  Sampling and image options now travel with each request instead of
  rebuilding the HTTP client on every change.
- **Composer, editor and model catalogue logic moved out of the widgets**
  into testable units (`ComposerNotifier`, `DrawingSession`,
  `ModelCatalogNotifier`), behind domain contracts for image
  normalisation, rendering, file dialogs and the clipboard; widgets no
  longer touch platform plugins directly. Enforced by the architecture
  test. Test suite grew from 254 to 406.
- **Dependencies brought up to date.** Markdown is rendered by
  `flutter_markdown_plus`, the maintained successor of the discontinued
  `flutter_markdown` (same rendering); `flutter_highlight`, `highlight` and
  `collection` were declared but never used and are gone. Every other
  dependency is at its latest version.

### Fixed

- **A server error in the middle of a stream is reported.** Some servers
  send the OpenAI error envelope as a stream event rather than an HTTP
  status; it was skipped as an unknown chunk and the turn hung until the
  connection closed. It now ends the turn with the error banner.
- **Multi-byte characters split across two network packets** (accents,
  CJK, emoji) were decoded as replacement glyphs; the stream is now decoded
  as a whole.
- **A multi-megabyte stream line** (a base64 image) no longer gets re-split
  on every packet, which made large images arrive slowly.

## [0.5.2] - 2026-09-11

### Fixed

- **Nested tool parameters reach the tool as objects.** A tool schema that
  describes a nested type through `$defs` + `$ref` (rmcp, pydantic) is now
  inlined before it is sent to the model. Some runtimes read a parameter's
  type off the property without following the reference — Ollama's Qwen3
  parser among them — and handed the tool a JSON string where it expected
  an object. Runtimes that already resolved references (llama.cpp) see the
  same schema, spelled out.

## [0.5.1] - 2026-09-11

Maintenance release: no new features, no breaking changes. Existing
settings and chat history are read as-is.

### Changed

- **Codebase reorganised into explicit layers** — `core/`, `domain/`,
  `application/`, `infrastructure/`, `presentation/` — with the dependency
  direction enforced by an architecture test. Domain contracts now live
  next to their consumers; the OpenAI wire format is confined to one codec;
  `ChatSession` is split into an accumulator, a persister and the session
  itself; every conversation action (create / fork / rename / delete) goes
  through one controller; MCP runtime state (connection, tools, prompts)
  is no longer stored in the persisted server config. No user-facing
  behaviour change beyond the fixes below.
- **Stricter static analysis.** `strict-casts`, `strict-inference`,
  `strict-raw-types` and ~50 additional lint rules; the whole tree is
  `dart format`ted.
- **Test suite grew from 164 to 254 tests**, now covering the streaming
  pipeline end to end (`ChatSession`, `ChatSessionManager`,
  `ToolExecutor`), providers and the main widgets.

- **Outbound HTTP requests now identify the client.** Every request to the
  LLM API and to MCP servers carries
  `User-Agent: SpecterChat/<version> (<os>) Dart/<runtime>` instead of
  Dart's default `Dart/3.x (dart:io)`, so server-side logs can tell
  SpecterChat apart from other clients and which version is talking. A
  `User-Agent` set in a server's custom headers still takes precedence.
- **The MCP `clientInfo` reports the real app version.** It was pinned to
  `0.1.0` regardless of the build; it now follows `pubspec.yaml`, like the
  About section.

### Fixed

- **Stop really stops.** Pressing Stop while the model had already emitted a
  complete tool call used to execute that tool and start another model
  turn: the transport reported a cancelled request the same way as a
  finished one. Cancellation is now its own stream event; a stopped turn
  keeps its partial text and never runs tools or retries.
- **Deleting a conversation tears down its streaming session first**, so an
  in-flight stream can no longer keep writing to rows that are gone.
- **Message ids are strictly monotonic.** `ORDER BY id` is the canonical
  message order, but UUIDv7 ids minted within the same millisecond (parallel
  tool results, a fast local model) carried random low bits and could sort
  out of creation order. The generator now uses the 12-bit `rand_a` field
  as an intra-millisecond counter.
- **A conversation created while the session cap was reached could be
  handed to the UI already disposed** — the LRU pass no longer evicts the
  session it is creating.
- **Conversations created within the same second now keep a stable order**
  in the sidebar (`updated_at` has one-second precision; ties break on id).
- **Per-conversation settings edits are no longer lost when switching
  conversations** during the 500 ms save debounce.
- **A tool call no longer fails for good once the server has dropped the MCP
  session.** Streamable HTTP servers evict idle sessions (rmcp does after
  5 minutes without a request) and answer every later call carrying the old
  `mcp-session-id` with `404 Session not found`. The client used to surface
  that as a generic `Error POSTing to endpoint (HTTP 404)` to the model,
  retry the dead id on its SSE stream, and stay marked connected; the only
  way out was a manual reconnect. The transport now treats that 404 for what
  the spec says it is — the session is gone — forgets the id and stops the
  reconnection loop, and `McpService` opens a new session and replays the
  call once, so a pause in the conversation is invisible to the model.

## [0.5.0] - 2026-09-01

First release with prebuilt installers for macOS, Windows, and Linux.

### Breaking

- **macOS 11 and earlier are no longer supported.** The minimum is now
  macOS 12 (Monterey). Flutter 3.47 dropped support for older releases and
  raised the deployment target from 10.15 to 12.0, so this is imposed
  upstream rather than chosen. Users on Big Sur or older must stay on a
  previous build.
- The Flutter SDK floor moved to **3.47**, and the Dart SDK floor to **3.8**.
  Contributors on older SDKs will fail at `flutter pub get`.

### Added

- Cross-platform release pipeline producing a macOS `.dmg`, a Windows
  installer, and a Linux `.AppImage` plus `.deb`, published to GitHub
  Releases from a `v*` tag.
- Per-platform build instructions and an application screenshot in the
  README.

### Changed

- Upgraded to Flutter 3.47.2 across the release workflow, the DevContainer,
  and the documentation.
- Upgraded 81 packages, including Drift 2.34, Riverpod 3.4, mcp_dart 2.4,
  and Dio 5.11.
- The macOS build is a universal binary (Intel and Apple Silicon); the disk
  image is named accordingly.
- Linux artifacts are built on Ubuntu 22.04 so they remain usable on
  Debian 12 and Ubuntu 22.04, rather than only on newer distributions.
- Relicensed to MIT, with copyright attributed to Yoann Vanitou (YV17labs).
- Neutralized the Qwen hallucination-correction prompt.

### Fixed

- Thinking and reasoning content is now detected across the differing
  formats emitted by llama.cpp, mlx_vlm, and OpenAI-compatible servers.
- The Linux packaging step no longer fails for a missing
  `desktop-file-validate`, and fetches `appimagetool` from its maintained
  repository.
- A fresh clone can now run `flutter analyze` and `flutter test`: the Drift
  migration-test helpers are generated, not committed, and the step to
  generate them was undocumented.
- The DevContainer no longer runs `flutter create`, which rewrote the Linux
  application id and broke the desktop-entry window class match.

## [0.4.1] - 2026-05-01

### Fixed

- Tool results are persisted atomically, fixing an "Image unavailable" race
  when a result was read before its write completed.

## [0.4.0] - 2026-05-01

### Added

- A "Tell me more" selection menu, and the ability to fork a conversation
  from any message.

## [0.3.0] - 2026-04-23

### Added

- Image attachments are stored as blobs, with identifiers switched to
  UUIDv7.
- Stalled LLM streams are detected through per-model hooks, with Qwen3
  wired into stall recovery.

### Changed

- Streaming text renders through `MarkdownBody` directly.
- Chat memory is bounded by message pagination and provider auto-disposal.
- Flutter's image cache is capped and the MCP icon cache is bounded.
- Image bytes are cached across tool-loop iterations.

## [0.2.0] - 2026-04-21

### Added

- A status dot indicator on the MCP server icon.

### Changed

- Streaming text fades in per word with progressive markdown and a trailing
  brightness ramp.
- Blocks animate on fade-in, expand and collapse, and bubble height changes.

## [0.1.0] - 2026-04-19

Initial working client.

### Added

- Three-panel layout: conversation list, chat area, settings sidebar.
- Streaming responses against any OpenAI-compatible API, with a stop button
  and live token display.
- MCP integration over Streamable HTTP: multiple servers, tool discovery and
  execution, prompts, resources, icons, and tool annotations, with optional
  Bearer token authentication.
- Tool results rendered as ordered content blocks, with the call and its
  result merged into a single expandable block. MCP images are displayed
  inline and forwarded back to the model.
- Per-conversation settings with MCP server scoping, conversation
  duplication, and persisted context token counts.
- SQLite persistence through Drift, with a versioned migration strategy.
- Markdown rendering with syntax-highlighted code blocks, collapsible
  thinking blocks, and typewriter streaming.
- Dark theme based on the Zed One Dark palette, centralized through a
  `SpecterStyles` theme extension.
- Hallucinated tool-call XML is detected and corrected through an LLM hook
  system.
- Structured logging and global error handlers.
