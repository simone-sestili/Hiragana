# Hiragana — Configuration

> Purpose: document all user-configurable settings, their storage keys, types, default values, and effects on app behavior.
> Source files: [`lib/domain/entities/app_settings.dart`](../lib/domain/entities/app_settings.dart), [`lib/core/constants/app_constants.dart`](../lib/core/constants/app_constants.dart), [`lib/data/storage/local_storage_service.dart`](../lib/data/storage/local_storage_service.dart), [`lib/providers/settings_provider.dart`](../lib/providers/settings_provider.dart)

---

## 1. Settings overview

All settings are encapsulated in the `AppSettings` entity and stored as a single JSON object in SharedPreferences under the key `app_settings`. The `SettingsNotifier` provider manages reading and writing settings. Every setting change is persisted immediately with no explicit "Save" action.

Settings are loaded before `runApp()` and injected into `ProviderScope` as an override, so they are available synchronously to all providers and screens on first render.

---

## 2. Settings reference

### Appearance

| Setting | Field | Type | Default | Storage key (legacy) | Effect |
|---|---|---|---|---|---|
| Theme mode | `themeMode` | `AppThemeMode` | `dark` | `theme_mode` | Controls MaterialApp's `themeMode`: `ThemeMode.system`, `.dark`, or `.light` |

`AppThemeMode` enum values: `system`, `dark`, `light`

---

### AI Providers

| Setting | Field | Type | Default | Notes |
|---|---|---|---|---|
| Selected provider | `selectedProvider` | `String` | `'azure'` | `'azure'` or `'gemini'`. Controls which `LLMService` is used for rewriting |
| Azure API key | `azureApiKey` | `String` | `''` | Required for Azure transcription and rewriting |
| Azure endpoint | `azureEndpoint` | `String` | `''` | Trimmed and trailing slash removed on save. Example: `https://myresource.openai.azure.com` |
| Azure deployment name | `azureDeploymentName` | `String` | `''` | The deployment name for both Whisper and GPT deployments (can differ — see note below) |
| Azure API version | `azureApiVersion` | `String` | `''` | e.g. `'2024-02-01'`. Added as query param to all Azure requests |
| Gemini API key | `geminiApiKey` | `String` | `''` | Required for Gemini rewriting. Stored under `StorageKeys.geminiApiKey` (`gemini_api_key`) as well as in the full settings JSON |

> **Note on Azure deployments:** The same deployment name is used for both the Whisper transcription endpoint and the GPT chat completions endpoint. If you deploy Whisper and GPT on separate deployments, this is a current limitation — the app uses a single `azureDeploymentName` value for both API paths. This is a known simplification that may be addressed in a future version.

---

### Notifications

| Setting | Field | Type | Default | Effect |
|---|---|---|---|---|
| Telegram chat ID | `telegramChatId` | `String` | `''` | If non-empty, `TelegramService` sends session content to this chat after completion. Leave empty to disable |

---

### Processing

| Setting | Field | Type | Default | Effect |
|---|---|---|---|---|
| Auto-simplify | `autoSimplify` | `bool` | `true` | If `true`, all blocks are automatically sent for LLM rewriting after segmentation, using the configured simplification strength |
| Simplification strength | `simplificationStrength` | `SimplificationStrength` | `moderate` | Depth of rewriting applied in auto-simplify and manual simplify mode |
| Show raw text by default | `showRawTextByDefault` | `bool` | `false` | Initial state of the raw/simplified toggle in `BlockEditorScreen` |

`SimplificationStrength` enum values:

| Value | Int | Prompt directive |
|---|---|---|
| `light` | 1 | Minor rewording, preserve original style |
| `moderate` | 2 | Clear language for a general audience |
| `strong` | 3 | Aggressive simplification, plain language, short sentences |

---

### Recording

| Setting | Field | Type | Default | Effect |
|---|---|---|---|---|
| Storage path | `storagePath` | `String` | `''` | If empty, platform default is used. If set, audio files are written here. Requires `WRITE_EXTERNAL_STORAGE` permission (Android). |
| High quality audio | `highQualityAudio` | `bool` | `false` | If `true`, recording uses a higher bitrate codec setting. Produces larger files. |
| Language code | `languageCode` | `String` | `'it'` | BCP-47 language tag sent to Azure Whisper as a hint. Default is Italian. |

---

### Other

| Setting | Field | Type | Default | Effect |
|---|---|---|---|---|
| Haptic feedback | `hapticFeedbackEnabled` | `bool` | `true` | If `true`, `HapticFeedback.selectionClick()` fires on tab navigation and key interactions |
| Keep screen awake | `keepScreenAwake` | `bool` | `true` | If `true`, wakelock is acquired during recording |
| Onboarding complete | `onboardingComplete` | `bool` | `false` | Set to `true` after the user completes the onboarding flow. Not user-visible in Settings |

---

## 3. SharedPreferences storage schema

| Key | Type in SharedPreferences | Content |
|---|---|---|
| `app_settings` (`StorageKeys.settings`) | `String` (JSON) | Full `AppSettings` serialized to a JSON object |
| `sessions` | `String` (JSON) | JSON array of all `TranscriptionSession` objects |
| `usage_statistics` *(inferred)* | `String` (JSON) | `UsageStatistics` serialized to a JSON object |

> **Historical keys (no longer active):** The `StorageKeys` class defines individual keys `theme_mode`, `selected_provider`, `simplification_strength`, `language_code`, `onboarding_complete`, `azure_api_key`, `azure_endpoint`, `gemini_api_key`. These were used in an earlier version that stored settings field by field. All settings are now stored as a single serialized `AppSettings` object under `app_settings`. The individual keys may still exist in the SharedPreferences store on devices that upgraded from the earlier version but are not read or written by the current code.

---

## 4. `SettingsNotifier` mutation methods

All methods in `SettingsNotifier` follow the same pattern: create a new `AppSettings` with `copyWith()`, set state, call `_persist()`.

| Method | Validates |
|---|---|
| `updateTheme(AppThemeMode)` | — |
| `updateProvider(String)` | — |
| `updateSimplificationStrength(SimplificationStrength)` | — |
| `updateLanguage(String)` | — |
| `updateAzureConfig({key, endpoint, deploymentName, apiVersion})` | Trims whitespace; strips trailing `/` from endpoint |
| `updateGeminiConfig({apiKey})` | Trims whitespace |
| `updateAutoSimplify(bool)` | — |
| `updateShowRawTextByDefault(bool)` | — |
| `updateHapticFeedback(bool)` | — |
| `updateKeepScreenAwake(bool)` | — |
| `updateHighQualityAudio(bool)` | — |
| `updateStoragePath(String)` | — |
| `updateTelegramChatId(String)` | Trims whitespace |
| `completeOnboarding()` | Sets `onboardingComplete = true` |

---

## 5. Non-user-configurable constants

These are hardcoded in [`lib/core/constants/app_constants.dart`](../lib/core/constants/app_constants.dart) and are not exposed in Settings.

| Constant | Value | Notes |
|---|---|---|
| `AppConstants.appName` | `'Hiragana'` | App display name |
| `AppConstants.tagline` | `'Where raw thoughts become clear'` | Used in onboarding/splash |
| `AppConstants.maxRecordingMinutes` | `60` | Recording auto-stops after 60 minutes |
| `AppConstants.audioSampleRate` | `44100` | Hz |
| `AppConstants.audioBitDepth` | `16` | bits |
| `TokenCostRates.azureGpt4Input` | `0.030` | USD per 1,000 prompt tokens |
| `TokenCostRates.azureGpt4Output` | `0.060` | USD per 1,000 completion tokens |
| `TokenCostRates.azureGpt4oInput` | `0.005` | USD per 1,000 prompt tokens |
| `TokenCostRates.azureGpt4oOutput` | `0.015` | USD per 1,000 completion tokens |
| `TokenCostRates.geminiProInput` | `0.00025` | USD per 1,000 prompt tokens |
| `TokenCostRates.geminiProOutput` | `0.0005` | USD per 1,000 completion tokens |

---

## 6. Secrets and credentials management

| Credential | Where stored | Configured by | Notes |
|---|---|---|---|
| Azure OpenAI API key | `AppSettings.azureApiKey` → SharedPreferences | User at runtime | Stored in plaintext in SharedPreferences. Not obfuscated. |
| Azure endpoint | `AppSettings.azureEndpoint` → SharedPreferences | User at runtime | Not a secret; just a URL |
| Gemini API key | `AppSettings.geminiApiKey` → SharedPreferences | User at runtime | Stored in plaintext |
| Telegram chat ID | `AppSettings.telegramChatId` → SharedPreferences | User at runtime | Not a secret; just an ID number |
| Telegram bot token | `TelegramConfig.botToken` in `telegram_config.dart` | Developer at compile time | File is gitignored. Use `.example` to bootstrap. |
| Better Stack source token | Hardcoded in `BetterStackLogger` | Developer (compile-time constant) | Authorizes log ingestion. Should be treated as a secret. See [`05-features.md#10-remote-logging`](./05-features.md#10-remote-logging) for security note. |

> **User-facing API keys are stored in plaintext SharedPreferences.** This is the standard practice for user-owned credentials on mobile (the user would need to enter them again if storage were encrypted differently). SharedPreferences is protected by the Android app sandbox — other apps cannot read them. This is an accepted security trade-off for this type of app.
