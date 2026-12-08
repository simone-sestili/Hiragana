<p align="center">
  <img src="assets/logo.png" alt="Hiragana logo" width="96">
</p>

<h1 align="center">Hiragana</h1>

<p align="center">
  Turn unstructured speech into clear, editable notes.
</p>

<p align="center">
  <a href="https://github.com/simone-sestili/hiragana/actions/workflows/ci.yml"><img src="https://github.com/simone-sestili/hiragana/actions/workflows/ci.yml/badge.svg" alt="Validate"></a>
  <a href="https://github.com/simone-sestili/hiragana/releases"><img src="https://img.shields.io/github/v/release/simone-sestili/hiragana?display_name=tag&sort=semver" alt="GitHub Release"></a>
  <a href="docs/07-permissions-and-platform.md"><img src="https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white" alt="Android"></a>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Portfolio%20Source%20License-lightgrey" alt="Portfolio Source License"></a>
</p>

Hiragana is an Android voice-notes app that records long-form thoughts,
transcribes them with Azure OpenAI, divides the result into semantic blocks,
and lets each block be clarified, compressed, rephrased, or structured with an
LLM.

![Hiragana Android app mockup showing recording, history, and statistics](docs/assets/app-mockup-light.png)

## Why Hiragana?

Many transcription tools stop at a searchable transcript. Writing assistants,
on the other hand, usually expect clean text as input. Hiragana connects the
two: speak naturally first, then refine the result in small, reversible units.

The name is intentional. Hiragana turns sounds into readable symbols; this app
turns spoken, unstructured thoughts into clear, editable text.

The project focuses on four product decisions:

- **Voice first:** capture an idea before editing interrupts it.
- **Block-level control:** rewrite one thought without regenerating the whole
  transcript.
- **Reversible changes:** preserve the original and keep every rewrite as a
  version.
- **Bring your own AI:** configure Azure OpenAI or Google Gemini at runtime.

## How it works

### From speech to a structured note

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/how-it-works-dark.png">
  <img alt="Hiragana pipeline: a recording is transcribed by Azure OpenAI into a stored raw transcript, which can be exported and is also the source text split into semantic blocks, each rewritten by Azure OpenAI or Gemini into a versioned note" src="docs/assets/how-it-works-light.png">
</picture>

A recording stays on the device until a transcript is requested. Audio is
captured as `.m4a`, and recordings longer than about ten minutes are split
first through an Android native method channel so each part fits the Azure
transcription limit. Azure OpenAI transcribes the audio through a `gpt-4o`
transcription deployment, and the raw transcript is stored untouched — nothing
downstream ever rewrites it.

That stored transcript is the source for everything else. A local segmenter
splits it into semantic blocks using sentence boundaries and timestamp pauses,
which makes each block an independent unit of editing: it can be rewritten on
its own, in one of several modes and strengths, without regenerating the rest.
Every rewrite is appended as a new version, so any earlier state stays
reachable.

Export currently covers the raw transcript, either copied to the clipboard or
pushed to a Telegram bot. Exporting rewritten blocks is not implemented yet, so
refined notes stay inside the app.

No transcript or API credential is routed through a Hiragana backend. AI
requests go directly from the device to the provider selected by the user.

### Inside the app

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/architecture-dark.png">
  <img alt="Hiragana component architecture: UI layer, Riverpod providers, domain layer, and data layer on the device, with local storage, the Android native audio-split channel, and external Azure OpenAI, Google Gemini, Telegram, and Better Stack services" src="docs/assets/architecture-light.png">
</picture>

The Flutter app is layered by responsibility. The UI renders provider state and
holds no business logic. The domain layer is pure Dart: immutable value objects,
service contracts, and typed `Result` errors, with no Flutter or platform
imports. The data layer implements those contracts and owns every disk, network,
and platform call. Riverpod providers sit between them, assembling services into
UI-facing state; they are seeded before the first frame, and every mutation is
persisted immediately, so there is no explicit save action.

```text
assets/         # images bundled with the Flutter application
docs/
├── assets/     # screenshots and repository-only presentation media
└── diagrams/   # diagram specifications and interactive HTML renderings
lib/
├── core/       # theme, configuration, logging, errors, shared utilities
├── data/       # audio, API clients, segmentation, Telegram, local storage
├── domain/     # entities and service contracts
├── providers/  # Riverpod state and dependency wiring
└── ui/         # navigation, screens, widgets, animations
```

Both diagrams are also published as self-contained interactive pages —
[how it works](docs/diagrams/how-it-works.html) and
[component architecture](docs/diagrams/architecture.html) — with search, focus,
relationship tracing, and image export. GitHub does not render HTML inline, so
open them from a local checkout.

See the deeper technical documentation:

| Document | Content |
|---|---|
| [Project context](docs/01-project-context.md) | Product goal, vocabulary, golden path |
| [Architecture](docs/02-architecture.md) | Layers, providers, dependencies, build |
| [Screens and navigation](docs/03-screens-and-navigation.md) | UI states and interactions |
| [Data model](docs/04-data-model.md) | Sessions, blocks, versions, statistics |
| [Features](docs/05-features.md) | Implemented behaviour and limitations |
| [Integrations](docs/06-integrations.md) | Azure, Gemini, Telegram, Better Stack |
| [Platform](docs/07-permissions-and-platform.md) | Android permissions and native code |
| [Configuration](docs/08-configuration.md) | Runtime settings and private build values |

## What is implemented

- Record, pause, resume, cancel, and import audio.
- Split long recordings through an Android native method channel.
- Transcribe with Azure OpenAI.
- Segment prose using sentence boundaries and timestamp pauses.
- Rewrite individual blocks with multiple modes and strengths.
- Preserve original text and block version history.
- Search, rename, favorite, delete, and re-transcribe sessions.
- Track token usage, estimated cost, and daily activity.
- Copy the raw transcript, or send it to a developer-configured Telegram bot
  and/or to your own [Campfire Notes](https://github.com/simone-sestili/campfire-notes)
  Inbox, one named entry per computer. A tap repeats the last destination; a
  long press chooses another.
- Persist sessions locally and optionally mirror them as app-specific JSON
  backups.

## Getting started

### Requirements

- Flutter `3.50.2` or a compatible stable release
- Android SDK and an Android emulator or physical device
- Android API 24 or newer

```bash
flutter pub get
flutter run
```

The app starts without secrets. Add Azure OpenAI or Gemini credentials from the
Settings screen when you want to use transcription or rewriting.

### Platform support

**Android is the only supported and tested platform.** Unused generated iOS and
web scaffolding has been removed so the repository reflects its real support
surface. Supporting another target would require a tested replacement for the
Android-native audio splitting channel, platform-specific permission handling,
and a dedicated CI job.

## Configuration

Remote diagnostics and Telegram export are disabled in a clean checkout.
Copy the example only if you operate those integrations yourself:

```bash
cp config/runtime.example.json config/runtime.local.json
flutter run --dart-define-from-file=config/runtime.local.json
```

`config/runtime.local.json` is ignored by Git. It supports:

| Key | Purpose | Default |
|---|---|---|
| `REMOTE_LOGGING_ENABLED` | Enables private developer diagnostics | `false` |
| `BETTERSTACK_INGESTION_HOST` | Better Stack ingestion endpoint | empty |
| `BETTERSTACK_SOURCE_TOKEN` | Better Stack ingestion credential | empty |
| `TELEGRAM_BOT_TOKEN` | Bot used by the optional Telegram export | empty |

Remote diagnostics exist to debug behaviour on a physical device after it
leaves the emulator or an attached development session. They are explicitly
opt-in and limited to technical events, timings, counts, provider names, and
status codes. Transcription content, prompts, chat IDs, API keys, endpoints,
paths, response bodies, and exception messages are not sent. A defensive
sanitizer also redacts sensitive metadata keys before transport.

Build-time values can still be extracted from a distributed mobile binary.
Use this feature only for private developer builds with a restricted,
rotatable ingestion token—not as a general-purpose production telemetry
system.

## Development

### Quality checks

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test --coverage
```

The test suite covers the semantic segmenter, entity versioning and
serialization, local persistence, usage accounting, pricing, Telegram message
boundaries, telemetry redaction, result handling, and application bootstrap.
GitHub Actions runs the same checks, enforces a 25% line-coverage baseline, and
builds a debug APK on every push and pull request. The baseline is intentionally
ratchetable as platform and UI seams become easier to isolate.

### Release model

`pubspec.yaml` holds the application version, and the release workflow
maintains it. After CI succeeds on the default branch, the workflow derives the
next [semantic version](https://semver.org) from the Conventional Commits made
since the latest tag: `feat` bumps the minor version, `fix`, `perf` and
`revert` bump the patch version, and a `!` or a `BREAKING CHANGE:` footer bumps
the major version. Other types (`build`, `chore`, `ci`, `docs`, `refactor`,
`style`, `test`) do not release. A release commits the bump, pushes the
`vMAJOR.MINOR.PATCH` tag, and publishes a GitHub Release with the APK attached.
See [Configuration](docs/08-configuration.md#5-app-version) for the details.

## Known trade-offs

- Export covers the raw transcript only. Sending a rewritten block, or a whole
  refined note, is not implemented yet.
- Azure transcription and Azure chat currently share one deployment name.
- User-provided API credentials are stored in `SharedPreferences`; a production
  security hardening pass should move them to platform secure storage.
- Session JSON is stored in `SharedPreferences`, which is practical for this
  personal-scale prototype but not a long-term database strategy.
- App-specific recordings and JSON backups are removed when the app is
  uninstalled. A user-controlled Storage Access Framework export is planned.
- There is no hosted demo because the primary experience depends on microphone,
  storage, and user-owned AI credentials. A recorded walkthrough is planned.

## License

Copyright © 2026 Simone Sestili. All rights reserved.

The source is public for portfolio review and technical evaluation, but it is
**not open source**. No permission is granted to reuse, modify, redistribute,
deploy, or sell the code, logo, name, or visual identity. See [LICENSE](LICENSE).

Issues containing feedback or reproducible bug reports are welcome. Pull
requests require prior agreement because accepting contributions affects
copyright ownership.
