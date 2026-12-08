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
| Campfire Notes send URL | `campfireSendUrl` | empty |
| Send button destination | `sendMode` | Telegram |

The Campfire Notes send URL can only add notes to the user's own server; like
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

The GitHub release workflow removes the `+BUILD` suffix and creates a
`vMAJOR.MINOR.PATCH` tag after CI succeeds on the default branch, provided that
release does not already exist.
