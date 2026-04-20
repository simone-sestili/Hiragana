# Hiragana

> A voice-first thinking tool that records spoken thoughts, transcribes them via Azure OpenAI, splits the transcription into semantic blocks, and lets users rewrite each block through LLM-powered modes.

---

## Documentation structure

| File | Content |
|---|---|
| [01-project-context.md](./docs/01-project-context.md) | Product purpose, domain vocabulary, user workflow, key calculations |
| [02-architecture.md](./docs/02-architecture.md) | App architecture, layer responsibilities, service topology, deployment |
| [06-integrations.md](./docs/06-integrations.md) | Azure OpenAI, Google Gemini, BetterStack — how they are integrated |
| [07-workflows.md](./docs/07-workflows.md) | Recording flow, transcription pipeline, block processing, export |

---

## Quick start for new developers / AI agents

### 1. Understand the product purpose
Read [01-project-context.md](./01-project-context.md) to understand what the app does, its domain vocabulary (`session`, `block`, `version`), and the golden-path workflow.

### 2. Orient yourself in the code
The app follows a clean-architecture layer structure inside `lib/`:
- `domain/` — entities and service contracts (no external dependencies)
- `data/` — service implementations (audio, LLM, transcription, storage)
- `providers/` — Riverpod state glue between data and UI
- `ui/` — Flutter screens and widgets

### 3. Understand the data flow
A recording → transcription → segmentation → block list → LLM rewriting pipeline is the core of the app. Read [07-workflows.md](./07-workflows.md) for the step-by-step.

### 4. Configure external APIs
The app requires API keys for Azure OpenAI (transcription + text processing) or Google Gemini (text processing only). Keys are entered in-app via `SettingsScreen` and persisted in `SharedPreferences`. See [06-integrations.md](./06-integrations.md).

### 5. Run the app
```bash
flutter pub get
flutter run
```
On first launch the app asks for microphone and storage permissions. Without an Azure API key, transcription and LLM rewriting will not work.

---

## Source code map

| What I'm looking for | Where to look |
|---|---|
| App bootstrap and initialization | [`lib/main.dart`](../lib/main.dart) |
| Domain entities (Session, Block, Settings…) | [`lib/domain/entities/`](../lib/domain/entities/) |
| Service contracts (interfaces) | [`lib/domain/services/`](../lib/domain/services/) |
| Audio recording implementation | [`lib/data/audio/audio_recorder_service.dart`](../lib/data/audio/audio_recorder_service.dart) |
| Audio chunking (native channel) | [`lib/data/audio/audio_chunker.dart`](../lib/data/audio/audio_chunker.dart) |
| Azure transcription implementation | [`lib/data/services/azure_transcription_service.dart`](../lib/data/services/azure_transcription_service.dart) |
| Semantic segmentation logic | [`lib/data/services/semantic_segmenter_impl.dart`](../lib/data/services/semantic_segmenter_impl.dart) |
| LLM manager (provider switching) | [`lib/data/llm/llm_manager.dart`](../lib/data/llm/llm_manager.dart) |
| Azure OpenAI LLM implementation | [`lib/data/llm/azure_openai_service.dart`](../lib/data/llm/azure_openai_service.dart) |
| Google Gemini LLM implementation | [`lib/data/llm/google_gemini_service.dart`](../lib/data/llm/google_gemini_service.dart) |
| All LLM prompt templates | [`lib/data/llm/prompt_templates.dart`](../lib/data/llm/prompt_templates.dart) |
| Local persistence (SharedPreferences) | [`lib/data/storage/local_storage_service.dart`](../lib/data/storage/local_storage_service.dart) |
| Riverpod providers | [`lib/providers/`](../lib/providers/) |
| Home screen (recording UI) | [`lib/ui/screens/home_screen.dart`](../lib/ui/screens/home_screen.dart) |
| Block editor screen | [`lib/ui/screens/block_editor_screen.dart`](../lib/ui/screens/block_editor_screen.dart) |
| History screen | [`lib/ui/screens/history_screen.dart`](../lib/ui/screens/history_screen.dart) |
| Settings screen | [`lib/ui/screens/settings_screen.dart`](../lib/ui/screens/settings_screen.dart) |
| App theme and colors | [`lib/core/constants/`](../lib/core/constants/) |
| Remote logger (BetterStack) | [`lib/core/logging/betterstack_logger.dart`](../lib/core/logging/betterstack_logger.dart) |
| Token pricing configuration | [`lib/core/constants/token_pricing.dart`](../lib/core/constants/token_pricing.dart) |
