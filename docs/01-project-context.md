# Hiragana — Project Context

> Purpose: provide the business and product context needed to understand why this app exists and who it is for.

---

## 1. What Hiragana does

Hiragana is a personal voice-first thinking tool for mobile (Android and iOS). Its tagline is *"Where raw thoughts become clear."*

### The problem

When people think through complex ideas — planning a project, working through a decision, drafting an argument — they often do it best by speaking out loud. But spoken language is messy: full of repetitions, filler words, half-formed sentences, and long tangents. Writing in real time is too slow to keep up with natural speech. Voice memos capture everything but produce an unstructured wall of text that requires heavy editing.

### The solution

Hiragana records the user's voice, transcribes it automatically via Azure OpenAI, and then splits the resulting text into **semantic blocks** — coherent chunks of thought. Each block can be independently rewritten by an LLM using one of several transformation modes (simplify, clarify, compress, expand, restructure, etc.). The user ends up with clean, structured notes from a raw voice recording, without ever having to type.

The app is designed to feel calm and minimal: a single large microphone button dominates the home screen, and the entire experience is optimised for low friction.

---

## 2. Domain vocabulary

| Term | Meaning |
|---|---|
| **Session** | A single recording event, from pressing record to pressing stop. Contains the audio file, the raw transcription, and all derived blocks. Maps to [`TranscriptionSession`](../lib/domain/entities/transcription_session.dart). |
| **Block** | A coherent semantic chunk of text extracted from the transcription. The primary unit the user reads and edits. Maps to [`SemanticBlock`](../lib/domain/entities/semantic_block.dart). |
| **Version** | One snapshot of a block's text — the original transcription or any AI-rewritten variant. Blocks accumulate versions as the user applies different rewrite modes. Maps to [`BlockVersion`](../lib/domain/entities/semantic_block.dart). |
| **Active version** | The version currently displayed for a block (`activeVersionIndex` on `SemanticBlock`). The user can navigate back to previous versions. |
| **Raw text** | The original transcription segment for a block, stored immutably in `rawText`. Never overwritten regardless of how many AI rewrites are applied. |
| **Rewrite mode** | The LLM transformation applied to a block: `simplify`, `clarify`, `compress`, `expand`, `rephrase`, `structure`, `executive`, `notes`. Defined in [`RewriteMode`](../lib/domain/entities/llm_entities.dart). |
| **Simplification strength** | A 1–3 scale controlling how aggressively the `simplify` mode rewrites text. Configured globally in settings and passed to the LLM prompt. |
| **Provider** | An AI backend: `azureOpenAI` or `googleGemini`. The user configures API keys per provider. |
| **Transcription** | The process of converting audio to text, performed by Azure OpenAI's audio transcription endpoint. |
| **Segmentation** | Splitting a raw transcription into blocks using pause-based (timestamp) or word-count heuristics. |
| **Chunk** | A sub-segment of an audio file created when a recording exceeds 9 minutes, to work around the Azure OpenAI API limit. |
| **Token** | A unit of text consumed by the LLM API. The app tracks input and output tokens per block version and accumulates them in `UsageStatistics`. |
| **Telegram Chat ID** | The user's personal Telegram chat identifier, entered in Settings → Notifications. Stored in `AppSettings.telegramChatId`. Used by `TelegramService` to deliver transcriptions to the user's Telegram account via the shared internal bot. |

---

## 3. User roles

Hiragana has no authentication system and no multi-user concept. It is a personal, single-user app.

| Role | Who they are | What they can do |
|---|---|---|
| **User** | The person running the app on their device | Record audio, review sessions, edit blocks, configure API keys, view usage statistics |

---

## 4. Core operational flow (golden path)

```
USER PRESSES RECORD
│
├─▶  Audio captured as .m4a (44.1 kHz, 16-bit mono or stereo)
│      Recording duration tracked in real time
│      Screen kept awake if setting is enabled
│
├─▶  USER PRESSES STOP
│      Audio file saved to device storage
│      (custom path from settings, or default /Recordings/Hiragana/)
│
├─▶  CHUNKING (if recording > 9 minutes)
│      Native platform channel splits audio via Android MediaExtractor
│      9-minute chunks with 10-second overlap — no re-encoding
│
├─▶  TRANSCRIPTION (Azure OpenAI audio endpoint)
│      Each chunk transcribed sequentially
│      Results concatenated into a single rawTranscription string
│      Detected language code stored on session
│
├─▶  SEMANTIC SEGMENTATION
│      If timestamps available → pause-based splitting (gap > 2 s = new block)
│      Otherwise → word-count heuristics (target ~50 words per block)
│      Each segment becomes a SemanticBlock with status = raw
│
├─▶  AUTO-SIMPLIFY (if enabled in settings)
│      Each block processed through LLM with simplify mode
│      New BlockVersion created and appended to block.versions
│      activeVersionIndex advances to the new version
│
└─▶  SESSION SAVED
       TranscriptionSession with status = completed persisted to SharedPreferences
       UsageStatistics updated with tokens and estimated cost
       Session appears in History screen
```

After the session is saved, the user can:
- Open the **Block Editor** to read, rewrite, undo, or manually edit any block
- Export the full session as text or copy individual blocks
- **Send the transcription to Telegram** via the "Telegram" button in the result sheet or History detail sheet
- Search and filter past sessions in the **History** screen
- Track cumulative token usage and costs in the **Statistics** screen

---

## 5. Key calculations

### Token cost estimation

Cost is computed per block version at creation time and summed into the session and global statistics.

```
block_cost = (input_tokens / 1_000_000) × input_price_per_million
           + (output_tokens / 1_000_000) × output_price_per_million
```

Prices per model are configured in [`token_pricing.dart`](../lib/core/constants/token_pricing.dart) and updated manually when provider pricing changes. Current reference rates (as of 2026-02-16):

| Model | Input ($/M tokens) | Output ($/M tokens) |
|---|---|---|
| GPT-4o Transcribe (Azure) | $6.00 | $10.00 |
| GPT-4o Mini Transcribe (Azure) | $3.00 | $5.00 |

### Average tokens per minute

```
average_tokens_per_minute = total_tokens / total_recording_minutes
```

Stored in `UsageStatistics.averageTokensPerMinute` and updated on each `addTokenUsage()` call.

---

## 6. Current status

| Component | Status |
|---|---|
| Audio recording (Android + iOS) | Production |
| Azure OpenAI transcription | Production |
| Azure OpenAI LLM rewriting | Production |
| Google Gemini LLM rewriting | Production |
| Audio chunking for long recordings | Production |
| Session history and search | Production |
| Usage statistics and cost tracking | Production |
| BetterStack remote logging | Production |
| Telegram transcription delivery | Production |
| Onboarding flow | Present (flag-gated, `onboardingComplete`) |

---

## 7. Quick references

| Topic | Where to look |
|---|---|
| Architecture | [`02-architecture.md`](./docs/02-architecture.md) |
| External integrations | [`06-integrations.md`](./docs/06-integrations.md) |
| Step-by-step workflows | [`07-workflows.md`](./docs/07-workflows.md) |
