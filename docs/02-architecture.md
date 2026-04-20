# Hiragana — Architecture

> Purpose: describe how the app is structured, how its internal layers communicate, and what external systems it depends on.

---

## 1. High-level overview

Hiragana is a single-process Flutter mobile application. There is no backend server. All logic runs on the user's device; external calls go exclusively to third-party AI APIs and a logging service.

```
┌─────────────────────────────────────────────────────────────────┐
│                     HIRAGANA FLUTTER APP                        │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │                      UI LAYER                            │   │
│  │  HomeScreen  HistoryScreen  BlockEditorScreen            │   │
│  │  StatisticsScreen  SettingsScreen                        │   │
│  │                    (ConsumerWidget / ConsumerStateful)   │   │
│  └──────────────────────┬───────────────────────────────────┘   │
│                         │ watch / read                          │
│  ┌──────────────────────▼───────────────────────────────────┐   │
│  │               PROVIDERS LAYER (Riverpod)                  │   │
│  │  recordingProvider   sessionsListProvider                 │   │
│  │  settingsProvider    blockProcessingProvider              │   │
│  │  statisticsProvider  currentSessionProvider               │   │
│  └────┬──────────────┬───────────────┬───────────────────────┘  │
│       │              │               │                           │
│  ┌────▼────┐  ┌──────▼──────┐  ┌────▼──────────────────────┐   │
│  │  DATA   │  │    DATA     │  │         DATA               │   │
│  │  AUDIO  │  │   STORAGE   │  │  LLM / TRANSCRIPTION /     │   │
│  │ record  │  │SharedPrefs  │  │  SEGMENTATION              │   │
│  │ player  │  │(JSON blobs) │  │  AzureOpenAI, Gemini       │   │
│  └────┬────┘  └─────────────┘  └────────────┬───────────────┘   │
│       │                                      │                   │
└───────┼──────────────────────────────────────┼───────────────────┘
        │                                      │
        │ device filesystem                    │ HTTPS
        ▼                                      ▼
   .m4a audio files              ┌─────────────────────────────┐
   (local storage)               │      EXTERNAL APIS          │
                                 │                             │
                                 │  Azure OpenAI               │
                                 │  ├─ audio transcription     │
                                 │  └─ chat completions (LLM)  │
                                 │                             │
                                 │  Google Gemini              │
                                 │  └─ generateContent (LLM)   │
                                 │                             │
                                 │  BetterStack                │
                                 │  └─ log ingestion (HTTPS)   │
                                 └─────────────────────────────┘
```

---

## 2. Internal layers

The `lib/` directory enforces a four-layer architecture. Dependencies flow downward only: UI → Providers → Data/Domain. The domain layer has no dependencies on any other layer.

### 2.1 Domain layer (`lib/domain/`)

The core of the app. Contains:
- **Entities** (`domain/entities/`) — pure Dart classes with no Flutter or external package imports (except `equatable`). These are the canonical data structures.
- **Service contracts** (`domain/services/`) — abstract classes that define what the data layer must implement. The domain layer never imports a concrete implementation.

```
domain/
├── entities/
│   ├── app_settings.dart        ← user configuration
│   ├── audio_recording.dart     ← audio file metadata
│   ├── llm_entities.dart        ← LLMProvider, LLMModel, RewriteMode, LLMRequest/Response
│   ├── semantic_block.dart      ← SemanticBlock, BlockVersion, BlockVersionType, BlockStatus
│   ├── transcription_session.dart ← TranscriptionSession, SessionStatus
│   └── usage_statistics.dart   ← UsageStatistics, DailyStatistics, …
└── services/
    ├── audio_service.dart       ← AudioRecorderService, AudioPlayerService contracts
    ├── llm_service.dart         ← LLMService, LLMManager contracts
    ├── semantic_segmenter.dart  ← SemanticSegmenter contract
    └── transcription_service.dart ← TranscriptionService contract
```

No concrete I/O code lives here. If you add a field to `SemanticBlock`, the domain layer is the only place that needs to change first.

### 2.2 Data layer (`lib/data/`)

Concrete implementations of the domain service contracts, plus all external I/O.

```
data/
├── audio/
│   ├── audio_recorder_service.dart  ← AudioRecorderServiceImpl (record package)
│   ├── audio_player_service.dart    ← AudioPlayerServiceImpl (just_audio)
│   ├── audio_chunker.dart           ← native platform channel for splitting .m4a
│   └── audio.dart                   ← barrel export
├── llm/
│   ├── azure_openai_service.dart    ← AzureOpenAIService (Dio → Azure REST API)
│   ├── google_gemini_service.dart   ← GoogleGeminiService (Dio → Gemini REST API)
│   ├── llm_manager.dart             ← LLMManagerImpl (provider switching, fallback)
│   ├── prompt_templates.dart        ← all versioned LLM prompts
│   └── llm.dart                     ← barrel export
├── services/
│   ├── azure_transcription_service.dart ← AzureTranscriptionService
│   └── semantic_segmenter_impl.dart     ← SemanticSegmenterImpl
└── storage/
    └── local_storage_service.dart   ← LocalStorageService (SharedPreferences + JSON)
```

### 2.3 Providers layer (`lib/providers/`)

Riverpod state management. Providers compose domain entities and data services into reactive state that the UI consumes.

```
providers/
├── service_providers.dart   ← llmManagerProvider, audioRecorderProvider,
│                               audioPlayerProvider, transcriptionServiceProvider,
│                               semanticSegmenterProvider, localStorageProvider
├── settings_provider.dart   ← settingsProvider (SettingsNotifier)
├── session_providers.dart   ← sessionsListProvider, recordingProvider,
│                               currentSessionProvider, showRawTextProvider
├── block_providers.dart     ← blockProcessingProvider (BlockProcessingNotifier)
├── statistics_providers.dart← statisticsProvider (StatisticsNotifier)
└── providers.dart           ← barrel export
```

Providers are pre-populated at startup by `main.dart`, which loads persisted data before `runApp()` and uses `ProviderScope.overrides` to inject the pre-loaded state:

```dart
// lib/main.dart
ProviderScope(
  overrides: [
    localStorageProvider.overrideWithValue(storageService),
    settingsProvider.overrideWith(() => SettingsNotifier(initialSettings, storageService)),
    sessionsListProvider.overrideWith(() => SessionsListNotifier(initialSessions, storageService)),
    statisticsProvider.overrideWith(() => StatisticsNotifier(initialStatistics)),
  ],
  child: const HiraganaApp(),
)
```

### 2.4 UI layer (`lib/ui/`)

Flutter widgets. All screens extend `ConsumerWidget` or `ConsumerStatefulWidget` (Riverpod). No business logic lives here — screens call provider methods and render state.

```
ui/
├── navigation/
│   └── app_navigation.dart    ← bottom navigation shell (IndexedStack of 4 screens)
├── screens/
│   ├── home_screen.dart       ← recording interface
│   ├── history_screen.dart    ← session list with search and filters
│   ├── block_editor_screen.dart ← per-block viewing and LLM processing
│   ├── statistics_screen.dart ← token usage and cost charts
│   └── settings_screen.dart   ← API key input, theme, language, preferences
├── widgets/
│   ├── microphone_button.dart    ← animated recording control
│   ├── semantic_block_card.dart  ← block display with version navigation
│   ├── session_history_card.dart ← session summary card for history list
│   ├── statistics_widgets.dart   ← chart widgets for statistics screen
│   └── undo_toast.dart           ← 5-second undo for deletions
└── animations/
    └── animations.dart           ← shared animation helpers
```

### 2.5 Core layer (`lib/core/`)

Shared utilities with no layer affiliation.

```
core/
├── constants/
│   ├── app_colors.dart      ← color palette (indigo primary, AMOLED black dark theme)
│   ├── app_theme.dart       ← Material 3 ThemeData construction
│   ├── app_typography.dart  ← text styles
│   ├── app_constants.dart   ← AppConstants, AnimationDurations, StorageKeys
│   └── token_pricing.dart   ← ModelPricing, TokenPricingConfig (update when prices change)
├── logging/
│   └── betterstack_logger.dart ← BetterStackLogger (fire-and-forget HTTPS log ingestion)
└── utils/
    ├── result.dart          ← Result<S, F> (Success/Failure) — used throughout data layer
    └── app_error.dart       ← typed error classes (AudioError, LLMError, TranscriptionError)
```

---

## 3. Communication patterns

### UI → Providers
Screens use `ref.watch()` to subscribe to state and `ref.read().method()` to trigger actions. No direct calls to data layer services.

### Providers → Data layer
Providers read services via other providers (e.g. `ref.read(llmManagerProvider)`). Services are singletons for the app lifetime, disposed on `ProviderScope` teardown.

### Data layer → External APIs (HTTPS)
All HTTP calls use [`Dio`](https://pub.dev/packages/dio). No custom retry logic; errors are wrapped in `Result<S, LLMError>` / `Result<S, TranscriptionError>` and returned to the caller.

### Data layer → Device filesystem
Audio files are written to and read from the device filesystem directly via `dart:io`. The path is determined at recording start (configurable via settings or default `/Recordings/Hiragana/recordings/`).

### Audio chunking → Native (Android)
Long recordings are split via a platform channel named `com.simos.hiragana/audio_split`. The Flutter side calls `splitAudio` with file path, chunk duration, overlap, and output directory. The Android Kotlin side uses `MediaExtractor` + `MediaMuxer` for lossless splitting. See [`audio_chunker.dart`](../lib/data/audio/audio_chunker.dart).

---

## 4. Infrastructure and deployment

- **Platform:** Android (primary) and iOS
- **Runtime:** Flutter + Dart
- **Distribution:** not published to Play Store or App Store (personal tool)
- **Build:** standard `flutter build apk` / `flutter build ipa`
- **No server-side component:** the app is entirely self-contained except for AI API calls

### Run locally

```bash
flutter pub get
flutter run          # connect a device or start an emulator first
```

### Build release APK

```bash
flutter build apk --release
```

### Environment / API key configuration

There are no environment files or build-time secrets. API keys are entered by the user at runtime in the Settings screen and stored in `SharedPreferences` on-device. See [`settings_screen.dart`](../lib/ui/screens/settings_screen.dart) and [`local_storage_service.dart`](../lib/data/storage/local_storage_service.dart).

### Storage

| What | Where |
|---|---|
| App settings, sessions, statistics | `SharedPreferences` (JSON-serialized) |
| Audio recordings (.m4a) | Device filesystem — configurable path, default `/Recordings/Hiragana/recordings/` |
| Temporary chunk files | System temp directory (`getTemporaryDirectory()`), deleted after transcription |

### Permissions requested at runtime

| Permission | Why |
|---|---|
| `RECORD_AUDIO` | Microphone access for recording |
| `STORAGE` / `MANAGE_EXTERNAL_STORAGE` | Write audio files to external storage on Android |
| `WAKE_LOCK` | Keep screen on during recording (optional, user-configurable) |

---

## 5. Design principles

- **No backend.** All processing is client-side. External APIs are called directly from the device. This keeps the app simple and gives the user full control of their data and API keys.
- **Clean architecture enforced by directory structure.** Domain entities and contracts have no data or UI imports. If a new feature requires external I/O, the data layer is the only valid location.
- **Riverpod as the single state truth.** Screens never hold business state — they observe providers. This makes state predictable and testable without Flutter widgets.
- **Result type over exceptions.** All data-layer methods that can fail return `Result<Success, Error>`. Exceptions are never propagated to the UI; errors are wrapped and surfaced as typed values.
- **LLM prompts are versioned and centralized.** All prompts live in [`prompt_templates.dart`](../lib/data/llm/prompt_templates.dart) and carry a `version` constant (`1.0.0`). Prompt changes are isolated from service logic.
- **Audio is never re-encoded.** The chunker uses `MediaExtractor + MediaMuxer` on Android to split files without quality loss. Chunks are deleted immediately after transcription.
