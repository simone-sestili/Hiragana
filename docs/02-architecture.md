# Hiragana — Architecture

> Purpose: describe the technical structure of the Flutter app — its layers, state management approach, key dependencies, and design decisions.
> Source files: [`lib/`](../lib/), [`pubspec.yaml`](../pubspec.yaml)

---

## 1. High-level architecture diagram

```
┌─────────────────────────────────────────────────────────────┐
│                        UI Layer                             │
│  screens/  │  widgets/  │  animations/  │  navigation/     │
│  (Flutter Widgets — no business logic, no direct I/O)       │
└───────────────────────────┬─────────────────────────────────┘
                            │ watches / reads / calls
┌───────────────────────────▼─────────────────────────────────┐
│                  State Management                            │
│                providers/ (Riverpod)                         │
│  RecordingNotifier │ SessionsListNotifier │ SettingsNotifier │
│  BlockProcessingNotifier │ StatisticsNotifier │ ...          │
└───────────────────────────┬─────────────────────────────────┘
                            │ calls domain interfaces
┌───────────────────────────▼─────────────────────────────────┐
│                     Domain Layer                             │
│  entities/  │  repositories/  │  services/ (interfaces)     │
│  (Pure Dart — no Flutter, no platform code)                  │
└───────────────────────────┬─────────────────────────────────┘
                            │ implemented by
┌───────────────────────────▼─────────────────────────────────┐
│                      Data Layer                              │
│  storage/  │  audio/  │  llm/  │  services/                 │
│  (All I/O: disk, network, platform audio APIs)               │
└───────────────────────────┬─────────────────────────────────┘
                            │ calls
┌───────────────────────────▼─────────────────────────────────┐
│                  External Services                           │
│  Azure Whisper  │  Azure OpenAI GPT  │  Google Gemini        │
│  Telegram Bot API  │  Better Stack Logging                   │
└─────────────────────────────────────────────────────────────┘
```

---

## 2. Layer breakdown

### UI layer (`lib/ui/`)

Responsibilities: render screens based on provider state, dispatch user gestures to providers, animate transitions.  
Must NOT: contain business logic, call storage or network directly, hold mutable state beyond ephemeral UI state (e.g., scroll position, text field controller).

```
lib/ui/
├── navigation/
│   └── app_navigation.dart    ← Bottom nav shell; IndexedStack of 4 tabs
├── screens/
│   ├── home_screen.dart       ← Recording interface (Tab 0)
│   ├── history_screen.dart    ← Session list with search/filter (Tab 1)
│   ├── statistics_screen.dart ← Usage analytics and charts (Tab 2)
│   ├── settings_screen.dart   ← App configuration (Tab 3)
│   ├── block_editor_screen.dart ← Block editing, pushed from History
│   └── screens.dart           ← Barrel export
├── widgets/
│   ├── microphone_button.dart  ← Animated recording button
│   ├── semantic_block_card.dart ← Block card with version controls
│   ├── session_history_card.dart ← Session card in History
│   ├── statistics_widgets.dart ← StatCard and chart components
│   ├── section_title.dart      ← Section header widget
│   ├── undo_toast.dart         ← Undo delete toast overlay
│   └── widgets.dart            ← Barrel export
└── animations/
    └── animations.dart         ← Reusable animation utilities
```

### State management (`lib/providers/`)

**Library:** `flutter_riverpod ^3.2.1`

Providers are the boundary between UI and domain. Each `Notifier` or `Provider` holds a slice of state or a service reference. State mutations always call through to storage (`_persist()`) synchronously — there is no delayed write strategy. All providers that manage persistent data are pre-seeded via `ProviderScope.overrides` in `main()` with the values loaded before `runApp()`.

| Provider | Type | Manages | Persisted |
|---|---|---|:---:|
| `settingsProvider` | `Notifier<AppSettings>` | All user settings | ✅ |
| `sessionsListProvider` | `Notifier<List<TranscriptionSession>>` | All sessions (ordered, latest first) | ✅ |
| `recordingProvider` | `Notifier<LiveRecordingState>` | Live recording state (idle/recording/paused/processing) | ❌ |
| `currentSessionProvider` | `StateProvider<TranscriptionSession?>` | Which session is open in BlockEditorScreen | ❌ |
| `blockProcessingProvider` | `Notifier<BlockProcessingState>` | Active AI processing for a block | ❌ |
| `showRawTextProvider` | `Notifier<bool>` | Toggle raw vs processed text in BlockEditorScreen | ❌ |
| `statisticsProvider` | `Notifier<UsageStatistics>` | Aggregate token/cost/session stats | ✅ |
| `providerBreakdownProvider` | `Provider<Map<LLMProvider, int>>` | Computed: tokens by provider | ❌ (derived) |
| `localStorageProvider` | `Provider<LocalStorageService>` | Storage service singleton (overridden in main) | — |
| `llmManagerProvider` | `Provider<LLMManager>` | LLM provider manager singleton | — |
| `audioRecorderProvider` | `Provider<AudioRecorderService>` | Audio recorder singleton | — |
| `audioPlayerProvider` | `Provider<AudioPlayerService>` | Audio player singleton | — |
| `transcriptionServiceProvider` | `Provider<TranscriptionService>` | Azure Whisper client (watches `settingsProvider`) | — |
| `semanticSegmenterProvider` | `Provider<SemanticSegmenter>` | Text segmentation service | — |

### Domain layer (`lib/domain/`)

Pure Dart. No Flutter imports, no platform code. Defines the data vocabulary and service contracts.

```
lib/domain/
├── entities/
│   ├── transcription_session.dart  ← Session (root entity)
│   ├── semantic_block.dart         ← Block + BlockVersion + enums
│   ├── app_settings.dart           ← All user preferences
│   ├── llm_entities.dart           ← LLMProvider, RewriteMode, LLMRequest/Response
│   ├── audio_recording.dart        ← AudioRecording, LiveRecordingState
│   ├── usage_statistics.dart       ← UsageStatistics, DailyStatistics
│   └── entities.dart               ← Barrel export
├── repositories/                   ← (abstract interfaces, thin)
└── services/
    ├── transcription_service.dart  ← TranscriptionService interface
    ├── llm_service.dart            ← LLMService + LLMManager interfaces
    ├── audio_service.dart          ← AudioRecorderService interface
    ├── semantic_segmenter.dart     ← SemanticSegmenter interface
    └── services.dart               ← Barrel export
```

### Data layer (`lib/data/`)

Concrete implementations of all domain service interfaces. Contains all I/O.

```
lib/data/
├── storage/
│   └── local_storage_service.dart  ← SharedPreferences wrapper; JSON serialize/deserialize
├── audio/
│   ├── audio_recorder_service.dart ← `record` package implementation
│   ├── audio_player_service.dart   ← `just_audio` implementation
│   ├── audio_chunker.dart          ← Splits long audio for Whisper's file size limit
│   └── audio.dart                  ← Barrel export
├── llm/
│   ├── azure_openai_service.dart   ← Azure OpenAI GPT REST client
│   ├── google_gemini_service.dart  ← Google Gemini REST client
│   ├── llm_manager.dart            ← LLMManagerImpl: routes requests to active provider
│   ├── prompt_templates.dart       ← Prompt construction for each RewriteMode
│   └── llm.dart                    ← Barrel export
└── services/
    ├── azure_transcription_service.dart ← Azure Whisper multipart upload
    ├── semantic_segmenter_impl.dart     ← Splits raw transcription into blocks
    └── telegram_service.dart            ← Telegram Bot API client (static methods)
```

### Core utilities (`lib/core/`)

```
lib/core/
├── config/
│   └── runtime_config.dart   ← Optional build-time values from dart-define
├── constants/
│   ├── app_constants.dart    ← AppConstants, StorageKeys, AnimationDurations, TokenCostRates
│   ├── app_colors.dart       ← AppColors (static color palette)
│   ├── app_theme.dart        ← MaterialApp theme builder
│   ├── app_typography.dart   ← AppTypography text styles
│   ├── token_pricing.dart    ← Per-model cost calculation helpers
│   └── constants.dart        ← Barrel export
├── utils/
│   ├── result.dart           ← Result<T, E> = Success<T> | Failure<E> (typed error handling)
│   └── app_error.dart        ← AudioError, TranscriptionError, LLMError typed error classes
└── logging/
    └── betterstack_logger.dart ← Opt-in, privacy-filtered developer diagnostics
```

---

## 3. State management in depth

### Startup pre-seeding

Before `runApp()`, `main()` loads all persistent state from SharedPreferences and injects it as provider overrides:

```dart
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

This means providers never need to do async loading — they start with real data. The UI never shows a loading state for persisted data.

### Persistence strategy

Every `Notifier` that manages persistent state calls `_persist()` at the end of every mutating method. `_persist()` calls the corresponding `LocalStorageService` save method. All saves are fire-and-forget (`await` is omitted intentionally to keep the UI non-blocking).

### Provider dependency: `transcriptionServiceProvider`

This provider `watch`es `settingsProvider`. When the user changes Azure credentials in Settings, the provider re-creates the `AzureTranscriptionService` with new credentials. No restart required.

```
settingsProvider ──watch──► transcriptionServiceProvider ──creates──► AzureTranscriptionService
                                                                        (with current API key/endpoint)
```

---

## 4. Key design principles

- **Clean architecture by layer.** The domain layer has zero Flutter/platform imports. Data layer never appears in UI. This boundary makes the logic testable and the UI replaceable.
- **Result type over exceptions.** All service methods return `Result<T, E>` (a sealed class with `Success` and `Failure` variants). Exceptions are never thrown across layer boundaries; errors are explicit and typed.
- **Pre-seeded providers, no async loading in UI.** The app pays the startup cost of loading all data before rendering. This eliminates loading skeletons and async edge cases in the UI layer.
- **Append-only block versions.** AI processing never mutates existing text; it always creates a new `BlockVersion`. This enables full undo/redo without a complex state machine.
- **Services as provider singletons.** Heavy services (`LLMManager`, `AudioRecorder`, `AudioPlayer`) are `Provider` instances (not `NotifierProvider`) initialized once and disposed with the `ProviderScope`. This avoids repeated initialization and ensures a single active audio session.
- **Opt-in remote diagnostics.** `BetterStackLogger` is a no-op unless explicitly enabled through build-time configuration. It accepts stable event names and privacy-filtered metadata; log failures never affect app behavior.

---

## 5. Third-party dependencies

| Package | Version | Architectural role |
|---|---|---|
| `flutter_riverpod` | `^3.2.1` | State management — all providers and notifiers |
| `shared_preferences` | `^2.2.3` | Primary local persistence (all data as JSON strings) |
| `record` | `^6.2.0` | Audio capture — implements `AudioRecorderService` |
| `just_audio` | `^0.10.5` | Audio playback — implements `AudioPlayerService` |
| `dio` | `^5.7.0` | HTTP client for Azure Whisper, LLM APIs, Telegram |
| `http` | `^1.6.0` | HTTP client used by `BetterStackLogger` |
| `path_provider` | `^2.1.5` | Platform-appropriate file system paths |
| `wakelock_plus` | `^1.2.8` | Keeps screen on during active recording |
| `fl_chart` | `^1.1.1` | Token usage trend charts on Statistics screen |
| `flutter_animate` | `^4.5.2` | Declarative animation on recording UI |
| `file_picker` | `^8.0.0` | System picker for imported audio |
| `package_info_plus` | `^8.3.0` | App version display in Settings |
| `equatable` | `^2.0.7` | Value equality for all domain entities |
| `uuid` | `^4.5.1` | UUID generation for session and block IDs |

---

## 6. Build and run

```bash
# Install dependencies
flutter pub get

# Run on Android device / emulator
flutter run

# Build release APK
flutter build apk --release

# Build release App Bundle (for Play Store)
flutter build appbundle --release
```

Azure and Gemini API keys are entered by the user at runtime in Settings. A
clean checkout needs no build-time values. Optional Telegram export and remote
diagnostics can be enabled with:

```bash
cp config/runtime.example.json config/runtime.local.json
flutter run --dart-define-from-file=config/runtime.local.json
```

The local JSON file is ignored by Git. Build-time values are still extractable
from a distributed mobile binary, so they are intended only for private
developer builds and restricted, rotatable credentials.
