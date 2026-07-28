# Hiragana — Project Context

> Purpose: provide the product and user context needed to understand why this app exists, who uses it, and what the core experience delivers.

---

## 1. What Hiragana does

Hiragana is a mobile app for capturing and structuring spoken thoughts. The user opens the app, taps a microphone button, and speaks freely — recording a stream of consciousness, a meeting note, a technical idea, or any unstructured thought. When recording stops, Hiragana sends the audio to Azure OpenAI's audio transcription endpoint (a `gpt-4o` transcription deployment), receives a raw text transcription, and automatically segments it into semantic blocks. Each block is an independently manageable chunk of text that can then be rewritten by an LLM in a chosen mode (simplified, clarified, compressed, structured as bullet points, etc.).

### The problem

Raw voice recordings are difficult to consume later. Playing back audio is slow and non-scannable. Automatic transcription produces a wall of text with no structure, punctuation irregularities, and the natural verbal noise of spoken language (filler words, incomplete sentences, repetition). The output of a voice recording app is usually hard to act on.

### The solution

Hiragana breaks the transcription into semantic blocks — paragraph-level units of meaning — and lets the user apply AI rewriting to each block individually or to all at once. The result is a set of clean, structured text notes derived from spoken audio, with the original raw transcription always preserved for reference.

---

## 2. Target user

The primary user is someone who thinks well out loud but struggles to produce written output — a developer, knowledge worker, student, or creative professional. They use Hiragana as a thinking-to-text bridge: recording long-form verbal reasoning and trusting the app to produce something usable at the other end. Technical sophistication is assumed: the user is comfortable configuring API keys and understands AI model concepts.

---

## 3. Domain vocabulary

| Term | Meaning |
|---|---|
| **Session** | A complete recording event: one audio file, one transcription, one set of blocks. Maps to `TranscriptionSession`. |
| **Block** | A semantically coherent chunk of text extracted from a transcription. The atomic unit of editing. Maps to `SemanticBlock`. |
| **Block version** | A single state of a block's content — original, or the result of one AI rewrite operation. Maps to `BlockVersion`. |
| **Rewrite mode** | The instruction given to the LLM when processing a block (simplify, clarify, compress, expand, rephrase, structure, executive summary, notes). Maps to `RewriteMode`. |
| **Simplification strength** | How aggressively the LLM rewrites (light / moderate / strong). Maps to `SimplificationStrength`. |
| **Provider** | An AI service backend: Azure OpenAI or Google Gemini. Maps to `LLMProvider`. |
| **Transcription** | The raw text output of the Azure OpenAI transcription endpoint applied to an audio recording. Stored in `TranscriptionSession.rawTranscription`. |
| **Segmentation** | The process that splits raw transcription text into blocks. Implemented in `SemanticSegmenterImpl`. |
| **Token** | Unit of LLM processing cost. The app tracks token usage per session and in aggregate via `UsageStatistics`. |

---

## 4. Core user journey (the golden path)

```
[USER OPENS APP]
│
├─▶  Record tab (HomeScreen)
│      User taps the central microphone button
│      → permission check (microphone + storage)
│      → recording starts, audio saved incrementally to .m4a file
│      → wakelock active if setting enabled
│
├─▶  User taps Stop
│      → recording file finalized
│      → status: transcribing
│      → audio file sent to the Azure OpenAI transcription API
│      → raw transcription text received
│
├─▶  Transcription complete
│      → SemanticSegmenterImpl splits text into blocks
│      → blocks stored on the session
│      → status: processing (if auto-simplify enabled)
│      → LLM rewrite requested for each block (selected provider)
│      → status: completed
│      → session saved to SharedPreferences
│      → (optional) Telegram notification sent with raw transcription
│
├─▶  History tab (HistoryScreen)
│      User taps session card
│      → navigates to BlockEditorScreen
│
├─▶  BlockEditorScreen
│      User reviews blocks, edits text, requests rewrites
│      → each rewrite creates a new BlockVersion
│      → undo/redo per block via version history
│
└─▶  [SESSION IS STORED, SEARCHABLE, EXPORTABLE]
```

---

## 5. Key app behaviors

These are the "laws" of the app — things a new developer must understand to avoid breaking the experience:

- **Sessions are immutable containers, blocks are mutable.** A session's metadata and raw transcription never change after creation; only the blocks within it are editable (via new versions).
- **Every write to state is immediately persisted.** The app pre-loads all data at startup and saves to SharedPreferences on every state change. There is no explicit "Save" action.
- **Block versions are append-only.** Rewriting a block does not overwrite its content; it adds a new `BlockVersion`. Users can always revert to any previous version.
- **The raw transcription is always preserved.** The original transcription output is stored in `TranscriptionSession.rawTranscription` and is never modified by AI processing.
- **AI providers are user-configured at runtime.** No API credentials are bundled with the app. Both Azure OpenAI and Gemini require the user to enter their own keys in Settings before the transcription/rewrite features work.
- **Optional developer integrations are build-time configured.** Telegram export and Better Stack diagnostics read values from `--dart-define-from-file`; they are disabled when values are absent. The Telegram chat ID remains user-configured at runtime.
- **Persistence has an app-specific fallback.** Sessions and statistics live in
  SharedPreferences and can be mirrored as JSON under the configured
  app-specific directory. The mirror can recover an individual missing
  preference entry, but it is not an uninstall-safe export.
- **Portrait orientation only.** The app locks orientation to portrait at startup via `SystemChrome.setPreferredOrientations`.
- **Remote diagnostics are opt-in.** Better Stack logging is intended for developer-operated builds on physical devices. It sends technical events and aggregate metrics only; user content, identifiers, credentials, paths, endpoints, response bodies, and exception messages are excluded and defensively redacted.

---

## 6. Current feature status

| Feature | Status |
|---|---|
| Voice recording (Android) | Implemented and tested |
| Azure OpenAI transcription | Implemented |
| Semantic block segmentation | Implemented and unit tested |
| LLM rewriting (Azure OpenAI) | Implemented |
| LLM rewriting (Google Gemini) | Implemented |
| Session history with search and filters | Implemented |
| Token usage and cost tracking | Implemented and unit tested |
| Telegram export | Optional developer configuration |
| Export session (copy) | Implemented |
| App-specific JSON mirrors | Implemented; not uninstall-safe |
| Audio playback in history | Implemented |
| Favorites and tags | Implemented |
| Additional platforms | Not included; Android is the explicit product scope |
| Statistics charts (fl_chart) | Implemented |

---

## 7. Quick references

| Topic | Where to look |
|---|---|
| Screens and navigation | [`03-screens-and-navigation.md`](./03-screens-and-navigation.md) |
| Architecture | [`02-architecture.md`](./02-architecture.md) |
| Data model | [`04-data-model.md`](./04-data-model.md) |
| Feature details | [`05-features.md`](./05-features.md) |
| External services | [`06-integrations.md`](./06-integrations.md) |
| Permissions and platform | [`07-permissions-and-platform.md`](./07-permissions-and-platform.md) |
| User settings | [`08-configuration.md`](./08-configuration.md) |
