# Hiragana — Configuration

Hiragana has two configuration layers:

1. user settings entered inside the app; and
2. optional developer-only build values supplied with
   `--dart-define-from-file`.

A clean checkout builds and runs without either layer being preconfigured.

## 1. User settings

`AppSettings` is persisted as JSON through `SharedPreferences`.

| Setting | Field | Default |
|---|---|---|
| Theme | `themeMode` | dark |
| AI provider | `selectedProvider` | Azure |
| Rewrite strength | `simplificationStrength` | moderate |
| Transcription language | `languageCode` | Italian |
| Auto simplify | `autoSimplify` | true |
| Show raw text | `showRawTextByDefault` | false |
| Haptic feedback | `hapticFeedbackEnabled` | true |
| Keep screen awake | `keepScreenAwake` | true |
| High-quality audio | `highQualityAudio` | true |
| Custom storage path | `storagePath` | empty |
| Azure API key | `azureApiKey` | empty |
| Azure endpoint | `azureEndpoint` | empty |
| Azure deployment | `azureDeploymentName` | empty |
| Azure API version | `azureApiVersion` | empty |
| Gemini API key | `geminiApiKey` | empty |
| Telegram chat ID | `telegramChatId` | empty |
| Campfire Notes computers (name + send URL each) | `campfireDestinations` | empty |
| Send button destination | `sendTarget` | Telegram |

`sendTarget` is `telegram`, `all` or the id of one computer. Settings saved
with the earlier single `campfireSendUrl` / `sendMode` are read as one computer
named _Campfire Notes_.

A Campfire Notes send URL can only add notes to the user's own server; like
the credentials below it is stored in plaintext `SharedPreferences`.

Azure and Gemini credentials are user-owned and sent only to the provider they
configure. They are currently stored in plaintext `SharedPreferences`. Android
app sandboxing limits ordinary cross-app access, but this is not equivalent to
hardware-backed secure storage. Migrating credentials to platform secure
storage is a documented hardening item.

## 2. Developer build values

Tracked template:
[`config/runtime.example.json`](../config/runtime.example.json)

Local file:

```text
config/runtime.local.json
```

The local file is ignored by Git. Supported keys:

| Key | Purpose | Required |
|---|---|---|
| `REMOTE_LOGGING_ENABLED` | Explicit Better Stack switch | Yes for diagnostics |
| `BETTERSTACK_INGESTION_HOST` | Ingestion endpoint | Yes for diagnostics |
| `BETTERSTACK_SOURCE_TOKEN` | Ingestion credential | Yes for diagnostics |
| `TELEGRAM_BOT_TOKEN` | Optional export bot | Yes for Telegram export |

Example:

```bash
cp config/runtime.example.json config/runtime.local.json
flutter run --dart-define-from-file=config/runtime.local.json
```

The values are read through
[`RuntimeConfig`](../lib/core/config/runtime_config.dart). Empty values have
safe behaviour: remote logging becomes a no-op and Telegram export reports
itself as unavailable.

## 3. Secret-handling rules

- Never commit `config/runtime.local.json`.
- Never place credentials in README files, fixtures, screenshots, workflow
  YAML, or command output.
- Rotate a credential immediately if it appears in Git history.
- Treat build-time values as extractable from an APK.
- Use a restricted, developer-only Better Stack source and Telegram bot.
- Do not add user content to remote diagnostic event names or metadata.
- Run a history-aware secret scanner before making the repository public.

## 4. Remote diagnostics privacy contract

Allowed diagnostic data:

- stable operation names;
- counts, durations, text lengths, and token totals;
- provider/model names;
- status codes and typed failure categories.

Prohibited diagnostic data:

- transcript, prompt, generated, or preview text;
- user/session/chat/block identifiers;
- API keys and token fragments;
- paths, file names, endpoints, and URLs;
- request/response bodies and raw exceptions.

`TelemetrySanitizer` enforces a defensive metadata-key denylist. Call sites are
still responsible for emitting stable, non-sensitive event names.

## 5. App version

The canonical version is declared in `pubspec.yaml`:

```yaml
version: MAJOR.MINOR.PATCH+BUILD
```

The version is managed by the release workflow, so do not edit it by hand.
After CI succeeds on the default branch, the workflow reads the
[Conventional Commits](https://www.conventionalcommits.org) made since the
latest `v*` tag and picks the next [semantic version](https://semver.org):

| Commits since the last tag | Bump |
| --- | --- |
| `type!:` subject or a `BREAKING CHANGE:` footer | major |
| `feat:` | minor |
| `fix:`, `perf:`, `revert:` | patch |
| only `build`, `chore`, `ci`, `docs`, `refactor`, `style`, `test` | no release |

When a release is due, the workflow sets `version:` in `pubspec.yaml` (the
`BUILD` number increases by one), builds the release APK, commits the bump as
`chore(release): vX.Y.Z [skip ci]`, pushes the `vX.Y.Z` tag, and publishes a
GitHub Release with the APK attached and notes grouped by commit type. The
rules live in `.github/scripts/conventional-release.sh`. The release APK is
signed with the debug key until a release signing config is added.
