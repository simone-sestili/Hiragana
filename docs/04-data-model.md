# Hiragana — Data Model

> Purpose: describe every domain entity, the local storage schema, file system paths, and the lifecycle of data through the app.
> Source files: [`lib/domain/entities/`](../lib/domain/entities/), [`lib/data/storage/local_storage_service.dart`](../lib/data/storage/local_storage_service.dart), [`lib/core/constants/app_constants.dart`](../lib/core/constants/app_constants.dart)

---

## 1. Entity relationship diagram

```
TranscriptionSession
│
│   id: String (UUID)
│   title: String
│   status: SessionStatus
│   audioFilePath: String?
│   rawTranscription: String?
│   languageCode: String?
│   recordingDuration: Duration?
│   createdAt: DateTime
│   updatedAt: DateTime
│   totalTokensUsed: int
│   estimatedCost: double
│   errorMessage: String?
│   tags: List<String>
│   isFavorite: bool
│
└──► blocks: List<SemanticBlock>
         │
         │   id: String (UUID)
         │   status: BlockStatus
         │   createdAt: DateTime
         │   updatedAt: DateTime
         │   activeVersionIndex: int
         │
         └──► versions: List<BlockVersion>
                  │
                  │   id: String (UUID)
                  │   text: String
                  │   createdAt: DateTime
                  │   type: BlockVersionType
                  │   rewriteMode: String?
                  │   provider: String?
                  │   model: String?
                  │   inputTokens: int?
                  │   outputTokens: int?
                  │   processingTimeMs: int?
                  │   (computed) totalTokens: int
                  │
                  └── [always at least one version: the original]
```

`AppSettings` and `UsageStatistics` are independent top-level entities stored separately.

---

## 2. Entity reference

### `TranscriptionSession`

**File:** [`lib/domain/entities/transcription_session.dart`](../lib/domain/entities/transcription_session.dart)

The root container for a single recording event. All fields after creation are immutable except `blocks`, `updatedAt`, `isFavorite`, `tags`, and the processing-derived fields (`totalTokensUsed`, `estimatedCost`, `status`).

| Field | Type | Notes |
|---|---|---|
| `id` | `String` | UUID v4, generated at creation |
| `title` | `String` | Auto-generated from first block text or date; editable |
| `status` | `SessionStatus` | See status lifecycle below |
| `audioFilePath` | `String?` | Absolute path to the `.m4a` recording file |
| `rawTranscription` | `String?` | Raw output from Azure OpenAI transcription; never modified |
| `blocks` | `List<SemanticBlock>` | Semantic segments; appended/updated but not reordered |
| `recordingDuration` | `Duration?` | Computed from audio file or measured during recording |
| `languageCode` | `String?` | BCP-47 language tag used for transcription (e.g. `'it'`) |
| `createdAt` | `DateTime` | UTC, set at creation |
| `updatedAt` | `DateTime` | UTC, updated on any mutation |
| `totalTokensUsed` | `int` | Sum of all `BlockVersion.totalTokens` in this session |
| `estimatedCost` | `double` | Computed cost in USD based on `TokenCostRates` |
| `errorMessage` | `String?` | Non-null only when `status == failed` |
| `tags` | `List<String>` | User-assigned or auto-suggested tags |
| `isFavorite` | `bool` | Controlled by user toggle in session card/editor |

**`SessionStatus` lifecycle:**

```
created ──► recording ──► paused ──► recording
                │
                └──► transcribing ──► processing ──► completed
                                              │
                                              └──► failed
```

| Value | Meaning |
|---|---|
| `created` | Session created, recording not started |
| `recording` | Microphone active, file being written |
| `paused` | Recording paused by user |
| `transcribing` | Audio file sent for transcription; awaiting response |
| `processing` | Raw transcription available; LLM rewriting blocks |
| `completed` | All blocks have at least one processed version |
| `failed` | Terminal error in transcription or processing |

---

### `SemanticBlock`

**File:** [`lib/domain/entities/semantic_block.dart`](../lib/domain/entities/semantic_block.dart)

A paragraph-level unit of meaning extracted from the raw transcription. Always has at least one `BlockVersion` (the original). `activeVersionIndex` points to the currently displayed version.

| Field | Type | Notes |
|---|---|---|
| `id` | `String` | UUID v4 |
| `status` | `BlockStatus` | `raw` / `processing` / `processed` / `failed` |
| `versions` | `List<BlockVersion>` | Append-only; index 0 is always the original |
| `activeVersionIndex` | `int` | Which version is currently displayed |
| `createdAt` | `DateTime` | |
| `updatedAt` | `DateTime` | |

---

### `BlockVersion`

**File:** [`lib/domain/entities/semantic_block.dart`](../lib/domain/entities/semantic_block.dart)

A single snapshot of a block's text content. Immutable after creation.

| Field | Type | Notes |
|---|---|---|
| `id` | `String` | UUID v4 |
| `text` | `String` | The actual text content |
| `createdAt` | `DateTime` | |
| `type` | `BlockVersionType` | How this version was produced |
| `rewriteMode` | `String?` | Which `RewriteMode` was applied (if AI-produced) |
| `provider` | `String?` | LLM provider name (e.g. `'azure'`) |
| `model` | `String?` | Model ID (e.g. `'gpt-4o'`) |
| `inputTokens` | `int?` | Prompt tokens consumed |
| `outputTokens` | `int?` | Completion tokens produced |
| `processingTimeMs` | `int?` | Wall-clock time for the LLM call |
| `totalTokens` (computed) | `int` | `(inputTokens ?? 0) + (outputTokens ?? 0)` |

**`BlockVersionType` enum values:**

| Value | Produced by |
|---|---|
| `original` | `SemanticSegmenterImpl` — never has AI fields set |
| `simplified` | LLM rewrite — `simplify` mode |
| `clarified` | LLM rewrite — `clarify` mode |
| `compressed` | LLM rewrite — `compress` mode |
| `expanded` | LLM rewrite — `expand` mode |
| `rephrased` | LLM rewrite — `rephrase` mode |
| `structured` | LLM rewrite — `structure` mode (outputs bullet list) |
| `executive` | LLM rewrite — `executive` mode (executive summary) |
| `notes` | LLM rewrite — `notes` mode (Cornell-style notes) |
| `manual` | User typed directly in the inline editor |
| `merged` | Two blocks merged into one |
| `reverted` | User reverted to original (creates a new copy of original text) |

---

### `AppSettings`

**File:** [`lib/domain/entities/app_settings.dart`](../lib/domain/entities/app_settings.dart)

All user preferences. Stored as a single JSON object in SharedPreferences.

See [`08-configuration.md`](./08-configuration.md) for the full settings table with defaults.

---

### `UsageStatistics`

**File:** [`lib/domain/entities/usage_statistics.dart`](../lib/domain/entities/usage_statistics.dart)

Aggregate statistics accumulated over all sessions.

| Field | Type | Notes |
|---|---|---|
| `totalRecordingTime` | `Duration` | Sum of all session durations |
| `totalSessions` | `int` | All-time session count |
| `totalBlocks` | `int` | All-time block count |
| `totalWords` | `int` | All-time word count from raw transcriptions |
| `totalCharacters` | `int` | All-time character count |
| `totalTokens` | `int` | All providers combined input tokens |
| `totalOutputTokens` | `int` | All providers combined output tokens |
| `azureTokens` | `int` | Azure input tokens only |
| `azureOutputTokens` | `int` | Azure output tokens only |
| `geminiTokens` | `int` | Gemini input tokens only |
| `geminiOutputTokens` | `int` | Gemini output tokens only |
| `totalEstimatedCost` | `double` | USD total across all providers |
| `azureEstimatedCost` | `double` | USD for Azure calls only |
| `geminiEstimatedCost` | `double` | USD for Gemini calls only |
| `dailyStats` | `List<DailyStatistics>` | Per-day breakdown; keyed by date string |
| `weeklyStats` | `List<WeeklyStatistics>` | Per-week breakdown |
| `monthlyStats` | `List<MonthlyStatistics>` | Per-month breakdown, persisted; backs the Stats period filter |
| `mostUsedMode` | `String?` | Most frequent `RewriteMode` by count |
| `averageTokensPerMinute` | `double` | totalTokens / totalRecordingTime.inMinutes |
| `averageWordsPerSession` | `double` | totalWords / totalSessions |

**`DailyStatistics`:** `date` (String, `'YYYY-MM-DD'`), `tokenCount`, `outputTokenCount`, `sessionCount`, `recordingMinutes`.

**`MonthlyStatistics`:** `year`, `month`, `sessions`, `tokens`, `outputTokens`, `azureOutputTokens`, `geminiOutputTokens`, `recordingTimeMs`, `words`, `cost`, `azureCost`, `geminiCost`. Stored under the `monthlyStats` key, added after the first release: files without it load with an empty list.

---

### `LLMEntities`

**File:** [`lib/domain/entities/llm_entities.dart`](../lib/domain/entities/llm_entities.dart)

Supporting enums and value types used across LLM-related code.

| Type | Values |
|---|---|
| `LLMProvider` | `azureOpenAI` (`'azure'`), `googleGemini` (`'gemini'`) |
| `LLMModel` (Azure) | `gpt4`, `gpt4Turbo`, `gpt4o`, `gpt4oMini` |
| `LLMModel` (Gemini) | `geminiPro`, `gemini15Pro`, `gemini15Flash` |
| `RewriteMode` | `simplify`, `clarify`, `compress`, `expand`, `rephrase`, `structure`, `executive`, `notes` |
| `SimplificationStrength` | `light` (1), `moderate` (2), `strong` (3) |

---

## 3. Local storage schema (SharedPreferences)

All data is stored as JSON-encoded strings. No SQLite, no Hive.

| SharedPreferences key | Content | Written by | Read by |
|---|---|---|---|
| `app_settings` | Full `AppSettings` object serialized to JSON | `LocalStorageService.saveSettings()` | `LocalStorageService.loadSettings()` |
| `sessions` | JSON array of all `TranscriptionSession` objects | `LocalStorageService.saveSessions()` | `LocalStorageService.getAllSessions()` |
| `usage_statistics` *(inferred)* | `UsageStatistics` serialized to JSON | `LocalStorageService.saveStatistics()` | `LocalStorageService.loadStatistics()` |

> **Note on key constants:** `app_settings` is defined as `StorageKeys.settings`. `sessions` is a private constant `_sessionsKey = 'sessions'` in `LocalStorageService` (not in `StorageKeys`). The older `StorageKeys` class also defines keys for individual settings fields (e.g., `theme_mode`, `selected_provider`) but these are no longer used — all settings are stored as a single serialized `AppSettings` object under `app_settings`.

---

## 4. File system paths

### Audio recordings

Audio files are `.m4a` format, recorded at 44100 Hz, 16-bit, AAC encoding (by default; high-quality mode uses higher bitrate).

| Platform | Default path when no custom path is set |
|---|---|
| Android | App-specific external directory under `Hiragana/recordings/` |

No other platform target is currently included in the repository.

Filename pattern: `YYYYMMDD_HHMMSS.m4a` (local time at recording start)

When the user initializes the storage location in Settings
(`AppSettings.storagePath`), Hiragana uses a subdirectory of the
platform-provided app-specific directory. No broad storage permission is
required.

### Backup file

`LocalStorageService` can mirror sessions and statistics as JSON below the
configured app-specific path. `restoreAllIfNeeded()` uses those mirrors only
when the corresponding SharedPreferences entry is missing and the configured
directory still exists. This is a local recovery aid, not an uninstall-safe
export. See [`local_storage_service.dart`](../lib/data/storage/local_storage_service.dart).

---

## 5. Data lifecycle

### New session lifecycle

```
1. User starts recording
   → TranscriptionSession created with status=recording, stored in memory (sessionsListProvider)
   → AudioRecorderService begins writing audio to disk at the target path

2. User stops recording
   → AudioRecorderService finalizes the file
   → session.audioFilePath set to the finalized file path
   → status changed to: transcribing

3. Transcription call to Azure OpenAI
   → If audio > chunk size limit: AudioChunker splits file into chunks; each chunk transcribed separately
   → Results concatenated into rawTranscription
   → status changed to: processing (or completed if rawTranscription is empty)

4. Semantic segmentation
   → SemanticSegmenterImpl splits rawTranscription into paragraph-level blocks
   → Each block creates a SemanticBlock with one BlockVersion (type=original)
   → Blocks assigned to session.blocks

5. Auto-simplify (if AppSettings.autoSimplify == true)
   → BlockProcessingNotifier queues each block for LLM rewriting
   → Each block processed: new BlockVersion created (type=simplified, rewriteMode='simplify')
   → status changed to: completed when all blocks processed

6. Session persisted
   → sessionsListProvider saves full sessions list to SharedPreferences after every mutation
   → statisticsProvider updated with token counts
```

### Block version lifecycle

```
SemanticBlock created with versions: [BlockVersion(type=original, text=<raw segment>)]
                                      └─ activeVersionIndex = 0

User triggers rewrite:
  → BlockProcessingNotifier calls LLMManager.processBlock(block, mode, settings)
  → New BlockVersion appended to versions list
  → activeVersionIndex advanced to point at the new version
  → session saved via sessionsListProvider

User navigates versions (◀ ▶):
  → activeVersionIndex decremented / incremented
  → session saved (updated activeVersionIndex persisted)

User edits text manually:
  → New BlockVersion appended (type=manual)
  → activeVersionIndex advanced to new version
  → session saved
```
