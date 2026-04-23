# Hiragana — Integrations

> Purpose: document every external service the app calls — endpoints, authentication, request/response shapes, and failure behavior.
> Source files: [`lib/data/services/`](../lib/data/services/), [`lib/data/llm/`](../lib/data/llm/), [`lib/core/logging/betterstack_logger.dart`](../lib/core/logging/betterstack_logger.dart), [`lib/data/services/telegram_service.dart`](../lib/data/services/telegram_service.dart)

---

## 1. Azure OpenAI — Whisper transcription

**File:** [`lib/data/services/azure_transcription_service.dart`](../lib/data/services/azure_transcription_service.dart)  
**HTTP client:** `dio`  
**Provider:** `transcriptionServiceProvider` (watches `settingsProvider` — recreated on credential change)

### Purpose

Converts a recorded `.m4a` audio file into raw text using OpenAI's Whisper model deployed on Azure.

### Endpoint

```
POST {azureEndpoint}/openai/deployments/{azureDeploymentName}/audio/transcriptions
     ?api-version={azureApiVersion}
```

All three URL segments (`azureEndpoint`, `azureDeploymentName`, `azureApiVersion`) come from `AppSettings`.

### Request

```
Content-Type: multipart/form-data

Fields:
  file       : <audio binary, filename = original filename>
  model      : "whisper-1"
  language   : "it"   (or value from AppSettings.languageCode)
  response_format : "text"
```

### Authentication

```
api-key: {AppSettings.azureApiKey}
```

### Response

Plain text string — the raw transcription. Stored in `TranscriptionSession.rawTranscription`.

### Error handling

| Condition | Result |
|---|---|
| Empty API key, endpoint, or deployment | `Failure(TranscriptionError.notConfigured)` — no HTTP call made |
| HTTP 4xx/5xx | `Failure(TranscriptionError.requestFailed)` with status code and body in message |
| Network error | `Failure(TranscriptionError.networkError)` |
| Empty response | `Success("")` — treated as no speech detected |

### Audio chunking

Azure Whisper has a file size limit (25 MB). For long recordings that exceed this:
1. `AudioChunker` (see [`lib/data/audio/audio_chunker.dart`](../lib/data/audio/audio_chunker.dart)) splits the file into overlapping segments.
2. Each chunk is transcribed separately.
3. Results are concatenated (with overlap handling to avoid duplicated sentences at chunk boundaries).

---

## 2. Azure OpenAI — GPT-4 / GPT-4o text processing

**File:** [`lib/data/llm/azure_openai_service.dart`](../lib/data/llm/azure_openai_service.dart)  
**HTTP client:** `dio`  
**Routed through:** `LLMManagerImpl` when `LLMProvider.azureOpenAI` is the selected provider

### Purpose

Sends a constructed prompt (block text + rewrite instruction) to Azure OpenAI's chat completions endpoint and returns the rewritten text.

### Endpoint

```
POST {azureEndpoint}/openai/deployments/{azureDeploymentName}/chat/completions
     ?api-version={azureApiVersion}
```

### Request (JSON body)

```json
{
  "messages": [
    { "role": "system", "content": "<system prompt for the selected RewriteMode>" },
    { "role": "user",   "content": "<block text to rewrite>" }
  ],
  "max_tokens": <configured per mode>,
  "temperature": 0.3
}
```

Prompt construction is in [`lib/data/llm/prompt_templates.dart`](../lib/data/llm/prompt_templates.dart).

### Authentication

```
api-key: {AppSettings.azureApiKey}
```

### Response fields used

| JSON path | Used for |
|---|---|
| `choices[0].message.content` | Rewritten text → new `BlockVersion.text` |
| `usage.prompt_tokens` | `BlockVersion.inputTokens` |
| `usage.completion_tokens` | `BlockVersion.outputTokens` |

### Supported models

The deployment name is user-configured. The app does not enforce which model is deployed — the user must configure the correct deployment for their Azure resource. Model metadata is stored on `BlockVersion.model` as the deployment name.

---

## 3. Google Gemini — text processing

**File:** [`lib/data/llm/google_gemini_service.dart`](../lib/data/llm/google_gemini_service.dart)  
**HTTP client:** `dio`  
**Routed through:** `LLMManagerImpl` when `LLMProvider.googleGemini` is the selected provider

### Purpose

Alternative LLM backend for block rewriting. Functionally equivalent to the Azure OpenAI service from the app's perspective — same `LLMService` interface, same prompt modes.

### Endpoint

```
POST https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent
     ?key={AppSettings.geminiApiKey}
```

### Request (JSON body)

```json
{
  "contents": [
    {
      "parts": [{ "text": "<system prompt + block text combined>" }]
    }
  ],
  "generationConfig": {
    "temperature": 0.3,
    "maxOutputTokens": <per mode>
  }
}
```

### Response fields used

| JSON path | Used for |
|---|---|
| `candidates[0].content.parts[0].text` | Rewritten text |
| `usageMetadata.promptTokenCount` | `BlockVersion.inputTokens` |
| `usageMetadata.candidatesTokenCount` | `BlockVersion.outputTokens` |

### Models

Default model: `gemini-1.5-flash` (fastest, lowest cost). The model can be switched in `LLMManagerImpl.configureProvider()`. Model values are defined in the `LLMModel` enum in [`lib/domain/entities/llm_entities.dart`](../lib/domain/entities/llm_entities.dart).

### Authentication

API key passed as a query parameter: `?key={geminiApiKey}`. The key is entered by the user in Settings.

---

## 4. Telegram Bot API

**File:** [`lib/data/services/telegram_service.dart`](../lib/data/services/telegram_service.dart)  
**HTTP client:** `http` (dart:http)  
**Trigger:** Called after successful session completion if `AppSettings.telegramChatId` is set

### Purpose

Sends the processed session transcription to the user's personal Telegram chat via a bot.

### Endpoint

```
POST https://api.telegram.org/bot{botToken}/sendMessage
```

### Authentication

The bot token is embedded in the URL path. It is loaded from `TelegramConfig.botToken` (defined in `lib/core/constants/telegram_config.dart`, gitignored in production).

### Request (JSON body)

```json
{
  "chat_id": "{AppSettings.telegramChatId}",
  "text": "<message content>",
  "parse_mode": "HTML"
}
```

Multiple calls are made per session:
1. **Divider message:** session title, date, duration
2. **Content messages:** transcription text split into 4,096-character chunks at paragraph boundaries

### Error behavior

- All HTTP errors and exceptions are caught; the method returns `false`.
- A failed Telegram notification does not affect the session or any other app state.
- No retry logic.

### Configuration requirements

- `TelegramConfig.botToken`: must be set in `telegram_config.dart` at compile time. Use `.example` as template.
- `AppSettings.telegramChatId`: must be set by the user in Settings → Notifications. If empty, `TelegramService` returns `true` immediately without making any request.

---

## 5. Better Stack — remote logging

**File:** [`lib/core/logging/betterstack_logger.dart`](../lib/core/logging/betterstack_logger.dart)  
**HTTP client:** `http` (dart:http)  
**Active:** Always — no feature flag or toggle

### Purpose

Ships log events to Better Stack for production monitoring, error tracking, and debugging without physical device access.

### Endpoint

```
POST https://s1727065.eu-fsn-3.betterstackdata.com
```

### Authentication

```
Authorization: Bearer P3csLxy3HhD37ccH92b3W3gn
```

> **Security note:** Both the endpoint and the source token are hardcoded in the source file. This is acceptable for log ingestion (the risk is unauthorized log injection, not data exfiltration), but the token should be treated as a secret and rotated if exposed publicly.

### Request (JSON body)

```json
{
  "dt": "2024-01-15T10:30:00.000Z",
  "message": "Transcription started",
  "level": "info",
  "platform": "flutter",
  "data": { "sessionId": "...", "audioPath": "..." }
}
```

`level` values: `"debug"`, `"info"`, `"warning"`, `"error"`

### Usage in codebase

`BetterStackLogger` exposes static methods:

```dart
BetterStackLogger.debug('message', data: {'key': 'value'});
BetterStackLogger.info('message');
BetterStackLogger.warning('message', data: {...});
BetterStackLogger.error('message', data: {...});
```

Called from: data layer services (transcription, LLM, storage), providers (on significant state changes), and the app startup sequence in `main()`.

### Failure behavior

All exceptions inside `BetterStackLogger` are caught in a `try/catch` and discarded silently. Log shipping failures never propagate to the rest of the app.

---

## 6. Integration dependencies summary

| Integration | Credential location | Configured by | Failure behavior |
|---|---|---|---|
| Azure Whisper | `AppSettings.azureApiKey`, `azureEndpoint`, `azureDeploymentName`, `azureApiVersion` | User in Settings | `Failure(TranscriptionError)` returned; session status → `failed` |
| Azure OpenAI GPT | Same as Whisper | User in Settings | `Failure(LLMError)` returned; block status → `failed` |
| Google Gemini | `AppSettings.geminiApiKey` | User in Settings | `Failure(LLMError)` returned; block status → `failed` |
| Telegram Bot | `TelegramConfig.botToken` (compile-time) + `AppSettings.telegramChatId` (runtime) | Developer (bot token) + User (chat ID) | Silent `false` return; no user-visible error |
| Better Stack | Hardcoded endpoint and source token | Developer (compile-time) | Silent; all exceptions swallowed |
