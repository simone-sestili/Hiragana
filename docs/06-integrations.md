# Hiragana — Integrations

> Purpose: document every external service the app calls, how it is integrated, and what to update when credentials or endpoints change.
> Source files: [`lib/data/llm/`](../lib/data/llm/), [`lib/data/services/`](../lib/data/services/), [`lib/core/logging/`](../lib/core/logging/)

---

## 1. Azure OpenAI

Azure OpenAI is the primary external service. It handles two distinct operations: **audio transcription** and **LLM text rewriting**.

### 1.1 Transcription

**Purpose:** Convert a recorded .m4a audio file into text.

**Implementation:** [`azure_transcription_service.dart`](../lib/data/services/azure_transcription_service.dart)

**Endpoint pattern:**
```
POST {azureEndpoint}/openai/deployments/{deploymentName}/audio/transcriptions
  ?api-version={apiVersion}
```

**Request format:** `multipart/form-data`

| Form field | Value |
|---|---|
| `file` | The .m4a audio file (or a chunk of it) |
| `language` | BCP-47 language code from `AppSettings.languageCode` (omitted if `detectLanguage = true`) |
| `response_format` | `verbose_json` — required to get per-word timestamps |

**Authentication:** `api-key` header with the value from `AppSettings.azureApiKey`.

**Key behaviour — audio chunking:**
The Azure API truncates output for audio longer than approximately 10 minutes. If a recording exceeds 9 minutes, it is split into chunks of exactly 9 minutes with a 10-second overlap before calling this endpoint. Each chunk is transcribed separately and the results are concatenated. Chunks are deleted after transcription. See [`audio_chunker.dart`](../lib/data/audio/audio_chunker.dart).

**Error handling:**

| HTTP status | Error code | Meaning |
|---|---|---|
| 401 | `INVALID_API_KEY` | Wrong API key |
| 429 | `RATE_LIMIT` | Rate limit exceeded |
| timeout | `TIMEOUT` | Network timeout |
| other | `PROCESSING_FAILED` | Wrapped in `TranscriptionError` |

**How to update the API version:** change `AppSettings.azureApiVersion` in-app via the Settings screen. The value defaults to `'2024-06-01'` if not set.

---

### 1.2 LLM text rewriting

**Purpose:** Transform a block's text using one of the eight `RewriteMode` values.

**Implementation:** [`azure_openai_service.dart`](../lib/data/llm/azure_openai_service.dart)

**Endpoint pattern:**
```
POST {azureEndpoint}/openai/deployments/{deploymentName}/chat/completions
  ?api-version=2024-02-15-preview
```

**Request body (JSON):**
```json
{
  "messages": [
    { "role": "user", "content": "<prompt from PromptTemplates>" }
  ],
  "max_tokens": 4096,
  "temperature": 0.7
}
```

**Authentication:** `api-key` header.

**Response fields used:**

| Field path | Used for |
|---|---|
| `choices[0].message.content` | The rewritten text |
| `usage.prompt_tokens` | Stored as `inputTokens` on the `BlockVersion` |
| `usage.completion_tokens` | Stored as `outputTokens` on the `BlockVersion` |
| `choices[0].finish_reason` | Logged for debugging |

**Prompts:** all prompts are centralized in [`prompt_templates.dart`](../lib/data/llm/prompt_templates.dart) and versioned with `PromptTemplates.version = '1.0.0'`. Each mode maps to a dedicated static method:

| `RewriteMode` | Prompt method |
|---|---|
| `simplify` | `PromptTemplates.simplify(text, strength)` — strength-aware (1/2/3) |
| `clarify` | `PromptTemplates.clarify(text)` |
| `compress` | `PromptTemplates.compress(text)` |
| `expand` | `PromptTemplates.expand(text)` |
| `rephrase` | `PromptTemplates.rephrase(text)` |
| `structure` | `PromptTemplates.structure(text)` |
| `executive` | `PromptTemplates.executiveSummary(text)` |
| `notes` | `PromptTemplates.toNotes(text)` |

**Error handling:** same HTTP status mapping as transcription (401 → `INVALID_API_KEY`, 429 → `RATE_LIMIT`, timeout → `TIMEOUT`).

---

### 1.3 Configuration

All Azure credentials are stored per-app-install in `SharedPreferences` and set by the user in the Settings screen. No environment file or build-time secret is involved.

| Setting | `AppSettings` field | Required? |
|---|---|---|
| API key | `azureApiKey` | Yes |
| Resource endpoint | `azureEndpoint` | Yes (trailing slashes trimmed automatically) |
| Deployment name | `azureDeploymentName` | Yes (same deployment is used for both transcription and LLM) |
| API version | `azureApiVersion` | No (defaults to `'2024-06-01'`) |

The `transcriptionServiceProvider` reconstructs `AzureTranscriptionService` every time `settingsProvider` changes, so credentials take effect immediately without an app restart. See [`service_providers.dart`](../lib/providers/service_providers.dart).

---

## 2. Google Gemini

**Purpose:** LLM text rewriting — an alternative to Azure OpenAI for the block processing step. Does **not** handle transcription.

**Implementation:** [`google_gemini_service.dart`](../lib/data/llm/google_gemini_service.dart)

**Base URL:** `https://generativelanguage.googleapis.com/v1beta`

**Endpoint pattern:**
```
POST {baseUrl}/models/{modelId}:generateContent?key={apiKey}
```

**Request body (JSON):**
```json
{
  "contents": [
    {
      "parts": [{ "text": "<prompt from PromptTemplates>" }]
    }
  ],
  "generationConfig": {
    "temperature": 0.7,
    "maxOutputTokens": 4096
  }
}
```

**Authentication:** API key as a query parameter (`?key=...`). No `Authorization` header.

**Response fields used:**

| Field path | Used for |
|---|---|
| `candidates[0].content.parts[0].text` | The rewritten text |
| `usageMetadata.promptTokenCount` | `inputTokens` (falls back to `estimateTokens(prompt)` if absent) |
| `usageMetadata.candidatesTokenCount` | `outputTokens` (falls back to `estimateTokens(content)`) |

**Token count note:** Gemini does not always include `usageMetadata` in the response. When it is absent, the service estimates token counts from text length using a simple heuristic. These estimates will be less accurate than the Azure counts.

**Supported models:**

| Model | ID | Context |
|---|---|---|
| Gemini Pro | `gemini-pro` | 30 720 |
| Gemini 1.5 Pro | `gemini-1.5-pro` | 1 000 000 |
| Gemini 1.5 Flash | `gemini-1.5-flash` | 1 000 000 |

**Configuration:** set `AppSettings.geminiApiKey` in the Settings screen. No endpoint configuration required.

---

## 3. LLM Manager — provider switching and fallback

**Implementation:** [`llm_manager.dart`](../lib/data/llm/llm_manager.dart)

`LLMManagerImpl` holds a map of `{LLMProvider → LLMService}` and exposes a single `processText()` method that delegates to the currently selected provider.

**Fallback logic (`processTextWithFallback`):**
1. Call the current provider
2. If it fails and a fallback provider is configured, call the fallback with a request adapted to the fallback's first available model
3. Return the fallback result (or the original error if fallback also fails)

Providers are switched by the `settingsProvider` when the user changes the selected provider in Settings.

---

## 4. BetterStack (remote logging)

**Purpose:** Centralized, structured log ingestion for production debugging. Logs are sent from the app to BetterStack's EU data center over HTTPS.

**Implementation:** [`betterstack_logger.dart`](../lib/core/logging/betterstack_logger.dart)

**Ingestion endpoint:** `https://s1727065.eu-fsn-3.betterstackdata.com`

**Authentication:** `Authorization: Bearer <sourceToken>` header. The source token is hard-coded in the logger class.

**Log payload (JSON):**
```json
{
  "dt": "2026-04-20T10:00:00Z",
  "message": "Human-readable log message",
  "level": "info",
  "data": { "arbitrary": "fields" },
  "platform": "flutter"
}
```

**Log levels:** `debug`, `info`, `warn`, `error`

**Failure handling:** all HTTP errors from the logging call are silently swallowed. A logging failure never crashes or affects the app.

**Usage pattern throughout the codebase:**
```dart
BetterStackLogger.info('Session transcription complete', data: {
  'sessionId': session.id,
  'blockCount': session.blocks.length,
  'totalTokens': session.totalTokensUsed,
});
```

**To update the ingestion endpoint or token:** edit the constants `_ingestionHost` and `_sourceToken` in [`betterstack_logger.dart`](../lib/core/logging/betterstack_logger.dart).

---

## 5. Telegram Bot (outbound notifications)

**Purpose:** Send a transcription from any session to the user's personal Telegram chat, via a shared internal bot. Available from the transcription result sheet (immediately after recording) and from the History session detail sheet.

**Implementation:** [`telegram_service.dart`](../lib/data/services/telegram_service.dart)

**API base URL:** `https://api.telegram.org`

**Endpoint:**
```
POST https://api.telegram.org/bot{botToken}/sendMessage
```

**Authentication:** Bot token embedded in the URL path (compile-time constant in [`telegram_config.dart`](../lib/core/constants/telegram_config.dart)). No header required.

**Security model:** `telegram_config.dart` is excluded from version control via `.gitignore`. A `telegram_config.dart.example` template is committed in its place. The token is compiled into the app binary — acceptable for internal distribution only. For public app store releases the token should be moved to a server-side proxy.

**Request body (JSON):**
```json
{ "chat_id": "<user's chat ID>", "text": "<message text>" }
```
No `parse_mode` is set — all messages are sent as plain text to avoid 400 errors from unescaped characters in raw transcriptions.

**Send sequence:** for each session, two messages are posted in order:

| Step | Content |
|---|---||
| 1 | Plain-text divider identifying the session (title, date, word count) |
| 2+ | Transcription body — split into one or more messages if > 4 096 chars |

**Message splitting:** `_splitText()` walks back from the 4 096-char boundary to the nearest whitespace to avoid splitting mid-word.

**User configuration:** the user must enter their personal Telegram Chat ID in Settings → Notifications → Telegram. The value is stored in `AppSettings.telegramChatId` and persisted to `SharedPreferences` like all other settings. A collapsible in-app tutorial explains how to retrieve it via `@userinfobot`.

**Error handling:** all errors are logged to BetterStack and surfaced as an inline error message inside the sheet (never as a snackbar, which would be hidden behind the modal overlay). The function never throws.

**Key logged fields on failure:**

| BetterStack field | Content |
|---|---|
| `telegramError` | Telegram's API response body (e.g. `"Bad Request: chat not found"`) |
| `status` | HTTP status code |
| `dioMessage` | Dio exception message |

**To update the bot token:** replace the value of `TelegramConfig.botToken` in [`telegram_config.dart`](../lib/core/constants/telegram_config.dart) (never commit this file).

**How to find your Chat ID:** message `@userinfobot` on Telegram and copy the `Id:` field from its response.

---

## 6. Native platform channel (Android audio splitting)

This is not a third-party service but an integration with native Android code.

**Purpose:** split long audio recordings into chunks without re-encoding, using Android's `MediaExtractor` and `MediaMuxer`.

**Channel name:** `com.simos.hiragana/audio_split`

**Method called from Flutter:** `splitAudio`

**Arguments:**

| Argument | Type | Description |
|---|---|---|
| `filePath` | `String` | Absolute path to the source .m4a file |
| `chunkDurationSec` | `int` | Max chunk length in seconds (default 540 = 9 min) |
| `overlapSec` | `int` | Overlap between consecutive chunks (default 10 s) |
| `outputDir` | `String` | Temp directory for output chunk files |

**Returns:** `List<String>` — absolute paths to the chunk files.

**Flutter-side entry point:** [`audio_chunker.dart`](../lib/data/audio/audio_chunker.dart) — `AudioChunker.splitIfNeeded()`. If the recording is under 9 minutes, the original file path is returned in a single-element list and no platform call is made.
