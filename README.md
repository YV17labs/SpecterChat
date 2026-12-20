<p align="center">
  <img src="assets/logo.svg" width="128" height="128" alt="SpecterChat logo">
</p>

<h1 align="center">SpecterChat</h1>

<p align="center">
  A lightweight, cross-platform desktop chat client with MCP (Model Context Protocol) support and image generation.<br>
  Built with Flutter.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%20|%20Linux%20|%20Windows-blue" alt="Platforms">
  <img src="https://img.shields.io/badge/flutter-%3E%3D3.50-02569B?logo=flutter" alt="Flutter">
  <img src="https://img.shields.io/badge/license-MIT-green" alt="License">
</p>

<p align="center">
  <img src="assets/screenshot-mcp-tools.webp" width="800" alt="SpecterChat — a conversation with MCP tool calls, an inline screenshot returned by a tool, thinking blocks, and the settings sidebar">
</p>

---

SpecterChat connects to any OpenAI-compatible API (Ollama, LM Studio, vLLM, llama.cpp server, etc.) and lets you interact with MCP servers to extend your model's capabilities with external tools.

It is built and tested with today's local reasoning models that read images
and call tools: [Muse Glimmer 1.5 30B](https://huggingface.co/meta-models/Muse-Glimmer-1.5-30B)
and [Qwen 4 35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B).
Any model your server runs works the same way.

## Why SpecterChat?

Existing chat clients fail at one critical thing: when an MCP tool returns an image, they either don't display it or don't forward it to the model. SpecterChat solves this — images from MCP tools are rendered inline **and** sent back to the model as base64 so it can actually see them.

## Generate and edit images

<p align="center">
  <img src="assets/screenshot-image-generation.webp" width="49%" alt="SpecterChat with an image model selected — the user's photo of an icy shore, the boat the model painted onto it, and the Image panel: mode, aspect ratio, size, steps, seed, guidance, negative prompt, transparent background">
  <img src="assets/screenshot-image-annotation.webp" width="49%" alt="The annotation editor over a generated image — a red freehand circle around the boat; pen, ellipse, rectangle, mask brush and eraser tools, five colours, three stroke widths, undo/redo, and options to also attach a black-and-white mask or keep the original image">
</p>

Select an image model and the same conversation becomes an image studio.
Ask for a picture and it streams back inline with a progress bar; attach one
of your own (file picker, drag-and-drop or paste) and the model edits it.
Every generated image is re-sent as the reference on the next turn, so
*"now make it blue"* just works.

To change one region, open the built-in **annotation editor** from any image
in the conversation, circle what should change and name the colour in your
prompt — *"in the red area, …"*. Pen, ellipse, rectangle, mask brush and
eraser, five colours, three stroke widths, undo/redo; optionally attach a
black-and-white mask and the untouched original alongside. The **Image**
panel exposes mode (auto / generate / edit / chat), aspect ratio, size,
steps, seed, guidance, negative prompt and transparent background — as a
global default or per conversation.

Image models are discovered from the server's `GET /models` (entries tagged
`generation.kind = "image"`) and images come back in the OpenRouter
`images[]` convention. The reference server is
[Pictor](https://github.com/YV17labs/Pictor), an OpenAI-compatible gateway
for local image models (Apple Silicon and NVIDIA); the screenshots show
Qwen-Image 2.1 served by it.

## Features

- **3-panel layout** — conversation list, chat area, and settings sidebar
- **Streaming responses** with real-time token display and stop button
- **Markdown rendering** with monospace code blocks
- **Thinking/reasoning display** — collapsible chain-of-thought blocks
- **MCP integration** via Streamable HTTP — connect to multiple servers, discover tools, execute them
- **Image handling** — MCP `ImageContent` displayed inline and forwarded to the model
- **Image generation** — select an image model, prompt for a picture, watch it stream in with a progress bar
- **Image editing** — attach a reference (file, drag-and-drop or paste) or reuse any image in the conversation; generated images are re-sent on the next turn so follow-up edits just work
- **Annotation editor** — circle, box or mask a region, name the colour in the prompt, optionally attach a black-and-white mask
- **Image settings** — mode, aspect ratio, size, steps, seed, guidance, negative prompt, transparent background; global default or per conversation
- **Tool call display** — tool name, arguments (collapsible JSON), and results
- **Generation controls** — temperature, top-p, max tokens, frequency and presence penalties; by default temperature 1.0 and top-p 0.95, what both Muse Glimmer 1.5 and Qwen 4 recommend for reasoning
- **Reasoning level** — leave each model at its own default (Muse Glimmer 1.5 reasons at `xhigh`, Qwen 4 at `high`), or choose Off, Minimal, Low, Medium, High, Extra high or Max (the OpenAI API's `reasoning_effort`), globally or per conversation. Off works for a model that can stop reasoning, such as Qwen 4; one that cannot, such as Muse Glimmer 1.5, reasons at its lowest level
- **Local storage** — chat history and settings persisted in SQLite
- **Dark theme** by default

## Download

Prebuilt installers for each tagged release are on the
[Releases](https://github.com/YV17labs/specterchat/releases) page:

| Platform | Minimum version | File |
|----------|-----------------|------|
| macOS | 12 (Monterey) | `SpecterChat-<version>-macos-universal.dmg` (Intel + Apple Silicon) |
| Windows | 10 | `SpecterChat-<version>-windows-x64-setup.exe` |
| Linux | Ubuntu 22.04 / Debian 12 | `SpecterChat-<version>-linux-x86_64.AppImage` or `…-linux-amd64.deb` |

### The binaries are not signed yet

We have not paid for an Apple Developer Program membership ($99/year), so the
macOS build is only *ad-hoc* signed — no Developer ID certificate, no
notarisation. Gatekeeper cannot ask Apple whether the app is safe, so the first
launch is blocked with *"Apple could not verify SpecterChat.app is free of
malware"*. Nothing is wrong with the download; it is what an unnotarised app
looks like.

To run it anyway, strip the quarantine attribute the browser attached:

```bash
xattr -dr com.apple.quarantine /Applications/SpecterChat.app
```

Alternatively, open it once, then go to **System Settings → Privacy & Security**
and click **Open Anyway**. On macOS 15+ the right-click → **Open** trick no
longer works — the dialog only offers *Move to Trash* / *Done*.

On Windows, the installer is unsigned too: click **More info → Run anyway** at
the SmartScreen prompt.

## Building from Source

SpecterChat builds with the **latest stable Flutter** (3.50 or later) — the
release workflow and the DevContainer take the current stable release too.
Keep it current with `flutter upgrade`.

- **macOS:** `brew install --cask flutter` ([Homebrew](https://brew.sh)). The
  cask updates itself: `flutter upgrade`, not `brew upgrade`, brings the next
  release.
- **Windows, Linux:** follow Flutter's
  [install guide](https://docs.flutter.dev/get-started/install) for your
  platform (on Windows, put the SDK in a folder such as `C:\src\flutter`,
  not under Program Files).

Install your platform's toolchain (below), check it with `flutter doctor`, then,
on every platform:

```bash
git clone https://github.com/YV17labs/specterchat.git
cd specterchat
flutter pub get
dart run build_runner build
```

The Drift migration-test helpers are generated, not committed. Run this once
after cloning, otherwise `flutter analyze` and `flutter test` fail on
`test/infrastructure/persistence/migration_test.dart`:

```bash
dart run drift_dev schema generate --data-classes --companions \
  drift_schemas/ test/infrastructure/persistence/generated_migrations/
```

Official installers are produced by the tag-driven
[release workflow](.github/workflows/release.yml); the steps below build the
exact same artifacts locally.

### macOS (primary target)

Requirements: macOS 13.5+ and Xcode 15+ (16 recommended), installed from the
[App Store](https://apps.apple.com/app/xcode/id497799835) — the command-line
tools alone are not enough. Once installed, point the tools at it, accept the
licence and install its components:

```bash
sudo xcode-select -s /Applications/Xcode.app
sudo xcodebuild -license accept
sudo xcodebuild -runFirstLaunch
```

`flutter doctor` may still list missing iOS simulators; the desktop app does not
need them.

```bash
flutter run -d macos             # development
flutter build macos --release    # → build/macos/Build/Products/Release/SpecterChat.app
```

The app targets macOS 12 (Monterey) and builds a universal binary
(Intel + Apple Silicon). Release builds use `CODE_SIGN_IDENTITY = "-"` (ad-hoc);
signing with a real Developer ID and notarising in CI is deliberately not wired
up until the Apple Developer membership is bought — see
[the note above](#the-binaries-are-not-signed-yet).

Native plugins are resolved with Swift Package Manager, which Flutter runs
itself during the build: CocoaPods is not needed. A clone made while the
project still used it may keep an untracked `macos/Pods/` folder; delete it.

### Windows

Requirements: Windows 10+, [Git for Windows](https://git-scm.com/download/win),
and [Visual Studio 2022 or later](https://visualstudio.microsoft.com/downloads/)
(Community is enough — not VS Code) with the **"Desktop development with C++"**
workload.

Turn on **Developer Mode** (Settings → System → For developers, or
`start ms-settings:developers`): Flutter links the plugins with symlinks, and
Windows only lets a normal user create them in that mode — without it the build
stops with *"Building with plugins requires symlink support"*.

```powershell
flutter run -d windows           # development
flutter build windows --release  # → build\windows\x64\runner\Release\
```

Optionally, package the installer with [Inno Setup 6](https://jrsoftware.org/isinfo.php).
Its compiler is not put on the `PATH`; call it by its full path (this is the
default for an install for all users):

```powershell
& "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" /DMyAppVersion=<version> installers\windows\specterchat.iss   # → dist\
```

### Linux

Requirements (Debian/Ubuntu — adapt package names for other distributions):

```bash
sudo apt-get install curl git unzip xz-utils zip \
  clang cmake ninja-build pkg-config \
  libgtk-3-dev liblzma-dev libstdc++-12-dev \
  libx11-dev libxi-dev desktop-file-utils
```

`libstdc++-12-dev` is the one for Ubuntu 22.04 and Debian 12; on Ubuntu 24.04
install `libstdc++-13-dev`. `libx11-dev` and `libxi-dev` are for the window
plugin (`window_manager`), and `desktop-file-utils` for the packaging script,
which downloads `appimagetool` itself. SQLite needs nothing: the `sqlite3`
package ships its own build.

```bash
flutter run -d linux             # development
flutter build linux --release    # → build/linux/x64/release/bundle/
```

Optionally, package an AppImage and a `.deb`:

```bash
bash installers/linux/build_packages.sh <version>   # → dist/
```

**Alternative — DevContainer:** open the repo in VS Code with Docker and the
Dev Containers extension, select **"Reopen in Container"**, and Flutter plus
code generation are set up automatically; then `flutter run -d linux`.

## Development Workflow

### Running the app in dev mode

```bash
flutter run -d macos
```

Once running, the terminal offers interactive commands:

| Key | Action |
|-----|--------|
| `r` | **Hot reload** — applies code changes in ~1s, preserves app state (current conversation, settings) |
| `R` | **Hot restart** — full restart, resets app state |
| `q` | Quit |

**VS Code**: press F5 (or Run > Start Debugging) and hot reload happens automatically on every save (Cmd+S).

### When to use what

| What you changed | What to do |
|------------------|------------|
| Widget, provider, service | Save the file, press `r` (or just Cmd+S in VS Code) |
| Freezed model or Drift schema | Run `dart run build_runner build`, then press `R` |
| `pubspec.yaml` (new dependency) | Run `flutter pub get`, then quit and re-run `flutter run -d macos` |
| Native code (macOS/Swift) | Quit and re-run `flutter run -d macos` |

### Common commands

```bash
# Install dependencies
flutter pub get

# Run code generation (after modifying models or database schema)
dart run build_runner build

# Watch mode — auto-regenerates on file changes (useful during model work)
dart run build_runner watch

# Regenerate Drift migration-test helpers (required once after cloning)
dart run drift_dev schema generate --data-classes --companions \
  drift_schemas/ test/infrastructure/persistence/generated_migrations/

# Static analysis — must report no issues (the release workflow runs it)
flutter analyze

# Run all tests
flutter test

# Run database tests only
flutter test test/infrastructure/persistence/

# Build release (macOS)
flutter build macos --release

# Build release (Windows)
flutter build windows --release

# Build release (Linux)
flutter build linux --release
```

## Database & Migrations

SpecterChat uses **Drift** (SQLite ORM) with a versioned migration strategy.

- Schema version history and migration steps are documented in `CLAUDE.md`
- Foreign key constraints are enforced at runtime (`PRAGMA foreign_keys = ON`)
- When modifying the database schema, follow **all** steps in order:
  1. Update table definitions in `lib/infrastructure/persistence/database.dart`
  2. Increment `schemaVersion`
  3. Add a migration step in `onUpgrade` (and update `onCreate` if needed)
  4. Regenerate Drift code:
     ```bash
     dart run build_runner build
     ```
  5. Export the new schema snapshot:
     ```bash
     dart run drift_dev schema dump lib/infrastructure/persistence/database.dart drift_schemas/
     ```
  6. Regenerate migration test helpers:
     ```bash
     dart run drift_dev schema generate --data-classes --companions \
       drift_schemas/ test/infrastructure/persistence/generated_migrations/
     ```
  7. Add a migration test in `test/infrastructure/persistence/migration_test.dart` (verify data preservation)
  8. Run all database tests:
     ```bash
     flutter test test/infrastructure/persistence/
     ```

## Usage

1. Start your LLM server (Ollama, LM Studio, etc.)
2. In the right sidebar, set the **Base URL**: Ollama's `http://localhost:11434/v1` is the default, LM Studio is `http://localhost:1234/v1`
3. Click the refresh button to load available models and select one
4. **Capabilities** says whether the model reads images (**Vision**) and calls tools (**Tools**). A server that publishes it in its model list (mlx-serve, OpenRouter) sets it; for one that does not (Ollama, LM Studio), select what the model does. Without Vision, no image is attached or sent to it; without Tools, no MCP tool is offered
5. **Photo Metadata**, shown for a model that takes images, says what "Save as…" writes into a picture: the original photo's metadata (camera, date, place) and a mark on AI-generated images
6. **Context Length** is the window your server runs the model with, which every count is made against. Ollama reports it once the model is loaded, and the panel shows it read-only: change it in Ollama's settings. For a server that does not report it, enter it yourself
7. Optionally add MCP servers (name + URL) and connect to them
8. Create a new conversation and start chatting
9. To generate or edit images, point the Base URL at an image server such as [Pictor](https://github.com/YV17labs/Pictor) and select an image model — the sidebar switches to the **Image** panel, and the attach button, drag-and-drop and paste all accept a reference picture

## Acknowledgments

The MCP Streamable HTTP transport in [`lib/infrastructure/mcp/streamable_http_transport.dart`](lib/infrastructure/mcp/streamable_http_transport.dart) is vendored from [mcp_dart](https://pub.dev/packages/mcp_dart) (MIT, © 2025 Jhin Lee) with minor changes. See the file header for details.

## License

Released under the [MIT License](LICENSE). Third-party dependency licenses are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Copyright (c) 2026 Yoann Vanitou (YV17labs). SpecterChat is built and maintained by [YV17labs](https://www.yv17labs.com). Open source.
