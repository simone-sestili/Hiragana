# Hiragana — External Integrations

> Purpose: document every network boundary, how it is configured, and which
> data leaves the device.

## 1. Integration map

| Integration | Purpose | Credential source | Enabled by default |
|---|---|---|---|
| Azure OpenAI transcription | Audio to text | User settings | No |
| Azure OpenAI chat | Block rewriting | User settings | No |
| Google Gemini | Block rewriting | User settings | No |
| Telegram Bot API | Optional transcript export | Build-time developer config + user chat ID | No |
| Better Stack | Optional remote diagnostics | Build-time developer config | No |

Hiragana has no application backend. Requests go directly from the Android
device to the configured provider.

## 2. Azure OpenAI transcription

**Implementation:** [`azure_transcription_service.dart`](../lib/data/services/azure_transcription_service.dart)

```text
POST {azureEndpoint}/openai/deployments/{deployment}/audio/transcriptions
     ?api-version={apiVersion}
```

The audio file is sent as `multipart/form-data` with an `api-key` header.
Recordings above the configured duration threshold are split by the Android
native method channel and transcribed sequentially. Text and token usage are
aggregated before a `TranscriptionResult` is returned.

Data sent:

- audio selected or recorded by the user;
- optional language code;
- Azure deployment name as part of the URL.

The API key, endpoint, deployment, and API version are entered in Settings and
stored locally. They are never sent to Better Stack.

## 3. LLM rewriting

### Azure OpenAI

**Implementation:** [`azure_openai_service.dart`](../lib/data/llm/azure_openai_service.dart)

```text
POST {azureEndpoint}/openai/deployments/{deployment}/chat/completions
```

The request contains the selected block text plus the instruction generated for
the chosen rewrite mode. Authentication uses the `api-key` header.

### Google Gemini

**Implementation:** [`google_gemini_service.dart`](../lib/data/llm/google_gemini_service.dart)

```text
POST https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent
     ?key={geminiApiKey}
```

Gemini receives the same category of data: selected block text plus a rewrite
instruction. The API key is passed according to the Google API URL contract.

Both implementations return typed `Result` values. Authentication, rate-limit,
timeout, and general processing failures are converted to `LLMError`; response
bodies and exception messages are not forwarded to remote diagnostics.

## 4. Telegram export

**Implementation:** [`telegram_service.dart`](../lib/data/services/telegram_service.dart)

```text
POST https://api.telegram.org/bot{botToken}/sendMessage
```

The feature is active only when:

1. `TELEGRAM_BOT_TOKEN` is supplied with `--dart-define-from-file`; and
2. the user enters a Telegram chat ID in Settings.

The app sends a short session header followed by the transcript. Messages are
split at whitespace boundaries to remain below Telegram's 4,096-character
limit. The splitter is pure and unit tested.

The bot token is embedded in developer builds and can be extracted from an APK.
Use a restricted bot intended for this integration and rotate it when needed.
Chat IDs, message previews, transcript content, bot-token prefixes, response
bodies, and Telegram error descriptions are excluded from remote diagnostics.

## 5. Better Stack developer diagnostics

**Implementation:** [`betterstack_logger.dart`](../lib/core/logging/betterstack_logger.dart)

Remote diagnostics solve a narrow development problem: understanding failures
on a physical device after it leaves an emulator or attached debugger.

They are enabled only when all three conditions are present:

```json
{
  "REMOTE_LOGGING_ENABLED": true,
  "BETTERSTACK_INGESTION_HOST": "https://your-source.example",
  "BETTERSTACK_SOURCE_TOKEN": "replace-with-a-restricted-token"
}
```

Keep these values in `config/runtime.local.json`, which is ignored by Git, and
run:

```bash
flutter run --dart-define-from-file=config/runtime.local.json
```

Useful diagnostics retained:

- stable lifecycle and operation events;
- durations, item/chunk counts, and text lengths;
- provider/model names and completion reasons;
- HTTP status codes and typed failure categories;
- aggregate token usage.

Data intentionally excluded:

- recordings, transcripts, prompts, generated content, and previews;
- API keys, authorization headers, and token fragments;
- chat, session, and block identifiers;
- file names, paths, endpoints, and URLs;
- request/response bodies and raw exception messages.

`TelemetrySanitizer` applies a second defensive redaction pass to metadata keys.
Transport failures are swallowed so diagnostics can never break the app.

Build-time credentials are not secure in a distributed binary. This mode is for
private developer builds with restricted, rotatable ingestion credentials, not
general production analytics.

## 6. Failure behaviour

| Integration | User-visible result | App stability |
|---|---|---|
| Azure transcription | Typed transcription failure | Session can move to `failed` |
| Azure/Gemini rewrite | Typed block-processing failure | Original block remains available |
| Telegram | Send returns `false` | Main transcription flow remains successful |
| Better Stack | No user-visible result | All transport failures are ignored |
