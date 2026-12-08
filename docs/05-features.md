# Hiragana — Features

> Purpose: describe each major feature in detail — what it does, the user-facing behavior, the implementation entry points, and any noteworthy constraints.
> Source files: all of [`lib/`](../lib/)

---

## 1. Voice recording

**Entry point:** [`lib/data/audio/audio_recorder_service.dart`](../lib/data/audio/audio_recorder_service.dart) — `AudioRecorderServiceImpl`  
**Provider:** `audioRecorderProvider` → `recordingProvider` (`RecordingNotifier`)  
**Trigger:** Microphone button on HomeScreen

### What it does

Records microphone audio and writes it to a `.m4a` file in real time. Provides a live amplitude stream used to animate the microphone button's pulse effect.

### Behavior details

- **Format:** AAC / `.m4a`, 44,100 Hz sample rate, 16-bit depth (standard mode). High quality mode increases bitrate.
- **Maximum duration:** 60 minutes (`AppConstants.maxRecordingMinutes`). Recording is automatically stopped at this limit.
- **File location:** Configured storage path (default per platform). See [`07-permissions-and-platform.md`](./07-permissions-and-platform.md) for paths.
- **File naming:** `YYYYMMDD_HHMMSS.m4a` using local time at recording start.
- **Permission check:** `AudioRecorderServiceImpl` calls `_recorder.hasPermission()` before starting. If permission is denied, recording does not start and the error is surfaced to the UI via `RecordingNotifier`.
- **Wakelock:** `wakelock_plus` is acquired when recording starts (if `AppSettings.keepScreenAwake` is enabled) and released when recording ends.
- **Pause/resume:** The `record` package supports native pause/resume; audio is written to the same file continuously.

### State machine

```
idle ──► recording ──► paused ──► recording ──► [finalize] ──► transcribing
              └────────────────────────────────► [finalize] ──► transcribing
```

---

## 2. Audio transcription (Azure OpenAI)

**Entry point:** [`lib/data/services/azure_transcription_service.dart`](../lib/data/services/azure_transcription_service.dart) — `AzureTranscriptionService`  
**HTTP client:** `dio`  
**Called by:** `RecordingNotifier` after recording finalization

### What it does

Sends the recorded `.m4a` file to Azure OpenAI's audio transcription endpoint and returns the raw transcription text.

### Behavior details

- **API format:** Multipart form POST to `{azureEndpoint}/openai/deployments/{azureDeploymentName}/audio/transcriptions?api-version={azureApiVersion}`
- **Request fields:** `file` (audio binary), `model` (the configured Azure deployment name, e.g. `gpt-4o-transcribe`), `language` (BCP-47 code from `AppSettings.languageCode`, default `"it"`)
- **Authentication:** `api-key: {azureApiKey}` HTTP header
- **Chunking:** For recordings that exceed the transcription duration limit (roughly ten minutes), `AudioChunker` splits the file into overlapping segments. Each segment is transcribed separately and the results are concatenated. See [`lib/data/audio/audio_chunker.dart`](../lib/data/audio/audio_chunker.dart).
- **Validation:** The service checks for non-empty `azureApiKey`, `azureEndpoint`, and `azureDeploymentName` before making any request and returns a typed `Failure` if any are missing.
- **Error handling:** All HTTP errors return a `Failure<TranscriptionError>`. The session status is set to `failed` and `errorMessage` is populated.

---

## 3. Semantic segmentation

**Entry point:** [`lib/data/services/semantic_segmenter_impl.dart`](../lib/data/services/semantic_segmenter_impl.dart) — `SemanticSegmenterImpl`  
**Provider:** `semanticSegmenterProvider`  
**Called by:** `RecordingNotifier` after transcription

### What it does

Takes the raw transcription text and splits it into semantically coherent blocks — paragraph-level units of meaning. Each block becomes a `SemanticBlock` with one `BlockVersion` of type `original`.

### Segmentation logic

The segmentation algorithm analyzes the raw text for natural boundaries:
- Double newlines (paragraph breaks)
- Topic shifts indicated by sentence structure
- Lists or structured sequences in the spoken text
- Minimum block size (very short fragments are merged with adjacent blocks)

The result is a `List<SemanticBlock>` that reflects the natural structure of the spoken content rather than arbitrary line breaks.

---

## 4. LLM text rewriting

**Entry points:**  
- [`lib/data/llm/llm_manager.dart`](../lib/data/llm/llm_manager.dart) — `LLMManagerImpl` (router)  
- [`lib/data/llm/azure_openai_service.dart`](../lib/data/llm/azure_openai_service.dart) — Azure GPT-4/4o  
- [`lib/data/llm/google_gemini_service.dart`](../lib/data/llm/google_gemini_service.dart) — Gemini  
- [`lib/data/llm/prompt_templates.dart`](../lib/data/llm/prompt_templates.dart) — Prompt construction  
**Provider:** `blockProcessingProvider` → `BlockProcessingNotifier`

### What it does

Takes a `SemanticBlock` and a `RewriteMode` and produces a new `BlockVersion` by calling the configured LLM provider. Tracks token consumption and estimated cost.

### Rewrite modes

| Mode | What the LLM does |
|---|---|
| `simplify` | Rewrites the block in simpler language; applies `SimplificationStrength` |
| `clarify` | Removes ambiguity, adds precision without changing meaning |
| `compress` | Removes redundancy and filler; produces a shorter version |
| `expand` | Adds context and elaboration; produces a longer version |
| `rephrase` | Rewrites with different vocabulary while preserving meaning |
| `structure` | Converts prose to a structured bullet list |
| `executive` | Produces a one-paragraph executive summary of the block |
| `notes` | Produces Cornell-style notes (key points, summary, questions) |

### SimplificationStrength

Applied in `simplify` mode by varying the prompt instruction:

| Value | Prompt directive |
|---|---|
| `light` (1) | Minor rewording only; preserve original style |
| `moderate` (2) | Clear language for a general audience |
| `strong` (3) | Simplify aggressively; plain language, short sentences |

### Auto-simplify

If `AppSettings.autoSimplify` is `true`, `BlockProcessingNotifier` automatically processes all blocks after segmentation using `simplify` mode with the configured `SimplificationStrength`. The user can disable this in Settings.

### Token tracking

After each successful LLM call, `StatisticsNotifier.addTokenUsage(inputTokens, outputTokens, provider, model)` is called. The session's `totalTokensUsed` and `estimatedCost` are also updated.

### Cost calculation

Costs are computed using `TokenCostRates` constants (in USD per 1,000 tokens):

| Model | Input | Output |
|---|---|---|
| Azure GPT-4 | $0.030 | $0.060 |
| Azure GPT-4o | $0.005 | $0.015 |
| Gemini Pro | $0.00025 | $0.0005 |

---

## 5. Session management

**Entry points:** [`lib/providers/session_providers.dart`](../lib/providers/session_providers.dart) — `SessionsListNotifier`  
**Provider:** `sessionsListProvider`

### What it does

Maintains the canonical ordered list of all sessions, handles creation, updates, deletion, favoriting, and tagging. Persists to SharedPreferences on every change.

### Operations

| Operation | Provider method | Notes |
|---|---|---|
| Create session | `createSession()` | Called when recording starts |
| Update session | `updateSession(session)` | Called after any mutation (blocks, status, metadata) |
| Delete session | `deleteSession(id)` | Removes from list and persists; also deletes audio file from disk |
| Soft-delete (undo) | `softDeleteSession(id)` | Marks deleted in memory; delayed commit gives user undo window |
| Toggle favorite | `toggleFavorite(id)` | Flips `isFavorite` and persists |
| Add tag | `addTag(id, tag)` | Appends tag string and persists |

### Search and filter

Filtering is performed in the UI layer (`HistoryScreen`) by filtering the list from `sessionsListProvider` in memory. No separate query mechanism. Filter criteria:

- **Text search:** matches against `session.title`, `session.rawTranscription`, and `session.tags` (case-insensitive substring)
- **Favorites:** `session.isFavorite == true`
- **Today/This week/This month:** compares `session.createdAt` to current date

---

## 6. Statistics tracking

**Entry point:** [`lib/providers/statistics_providers.dart`](../lib/providers/statistics_providers.dart) — `StatisticsNotifier`  
**Provider:** `statisticsProvider`, `statisticsPeriodProvider`, `periodStatisticsProvider`, `providerBreakdownProvider`

### What it does

Accumulates aggregate usage data over the lifetime of the app. Updated after each LLM call and after each session completion.

### Update triggers

| Event | Notifier method called |
|---|---|
| LLM rewrite completed | `addTokenUsage(inputTokens, outputTokens, provider, model, cost)` |
| Session completed | `addSession(session)` — adds duration and word count |

Both methods also update the `DailyStatistics` entry for today and the `MonthlyStatistics` entry for the current month, creating it if it doesn't exist. Daily entries are capped at 30 days; monthly entries are kept indefinitely and carry output tokens and cost per provider.

### Period filter

`statisticsPeriodProvider` holds the month the Stats tab is filtered to (`null` = all time, the default; not persisted). `periodStatisticsProvider` returns the lifetime statistics or `UsageStatistics.forMonth()` for that month, and `providerBreakdownProvider` derives the Azure/Gemini output-token shares from it.

**Limit:** monthly totals only exist from the release that introduced them; earlier usage counts towards "All time" but towards no month.

---

## 7. Telegram notification

**Entry point:** [`lib/data/services/telegram_service.dart`](../lib/data/services/telegram_service.dart) — `TelegramService`  
**Trigger:** Called after successful session completion if `AppSettings.telegramChatId` is configured

### What it does

Sends the session's transcription content to a user-configured Telegram chat via the Telegram Bot API.

### Behavior details

- **Bot token:** Read from `TELEGRAM_BOT_TOKEN` through `--dart-define-from-file`. The integration is disabled when the value is absent.
- **Chat ID:** User-entered value from Settings → Notifications section. If empty, no notification is sent.
- **Message structure:** A divider header message (session title + date) followed by one or more text messages containing the transcription content
- **Message splitting:** Telegram enforces a 4,096-character limit per message. `TelegramService` splits long content at paragraph boundaries up to this limit.
- **Error handling:** All errors are swallowed — the service returns `false` on failure but never throws. A Telegram failure never affects the app's main recording/transcription flow.

### Sending to Campfire Notes as well

The same send button can deliver the transcription to the
[Campfire Notes](https://github.com/simone-sestili/campfire-notes) VS Code
extension, through the user's own Inbox server (`CampfireService`). A tap
repeats the last destination; a long press chooses Telegram, one of the user's
computers (each has its own name and send URL) or all of them, and remembers
the choice (`AppSettings.sendTarget`). Setup and data sent:
[External Integrations](06-integrations.md#5-campfire-notes-export).

---

## 8. App-specific JSON mirrors

**Entry point:** [`lib/data/storage/local_storage_service.dart`](../lib/data/storage/local_storage_service.dart) — `restoreAllIfNeeded()`  
**Called by:** `main()` before `runApp()`

### What it does

Sessions and statistics can be mirrored as JSON below the configured
app-specific storage directory. On startup, the app can recover one of those
preference entries if it is missing and the mirror remains available.

### Behavior details

- Checked once at startup before `runApp()`, not at runtime.
- Each sessions/statistics entry is checked independently.
- The mirror path is determined from the configured app-specific storage path.
- Errors during restore are logged via `BetterStackLogger` but do not crash the app — an empty state is used instead.
- Mirrors are updated after the corresponding data changes.
- Android may remove the entire directory on uninstall. This mechanism is not
  presented as a portable export or disaster-recovery system.

---

## 9. Export and copy

**Entry point:** `BlockEditorScreen` overflow menu  
**Uses:** Flutter's `Share` API / `Clipboard`

### What it does

Allows the user to share or copy the current session's content.

| Action | Content shared |
|---|---|
| Copy all | All active block version texts joined with newlines, copied to clipboard |
| Export / Share | System share sheet opened with the session's processed content as a text payload |
| Regenerate all | Queues all blocks for re-processing by the LLM with the current mode |

---

## 10. Remote logging

**Entry point:** [`lib/core/logging/betterstack_logger.dart`](../lib/core/logging/betterstack_logger.dart) — `BetterStackLogger`

### What it does

Ships privacy-filtered technical events to Better Stack for debugging private builds on physical devices, where emulator logs and an attached debugger are not available.

### Behavior details

- **Disabled by default.** Logging requires `REMOTE_LOGGING_ENABLED=true`, an ingestion host, and a source token.
- **Configuration:** Values are supplied from an ignored JSON file through `--dart-define-from-file`.
- **Transport:** HTTP POST through the `http` package.
- **Payload fields:** timestamp, stable event name, level, platform, and optional sanitized metadata.
- **Privacy boundary:** Transcriptions, prompts, previews, chat/session/block IDs, credentials, paths, endpoints, request/response bodies, and exception messages are not logged.
- **Defence in depth:** `TelemetrySanitizer` redacts sensitive metadata keys before transport even if a caller supplies one accidentally.
- **Error safety:** All exceptions inside `BetterStackLogger` are caught and discarded. Log failures never affect the app.

> **Security note:** A build-time value is not a durable secret once embedded in
> a distributed APK. Use remote diagnostics only in private developer builds
> with a restricted, rotatable ingestion source. Rotate any value that has ever
> been committed or otherwise exposed.
