# Hiragana — Permissions and Platform

> Purpose: document the runtime permissions required, file system paths used, platform-specific configurations, and anything that differs between Android and iOS.
> Source files: [`android/app/src/main/AndroidManifest.xml`](../android/app/src/main/AndroidManifest.xml), [`ios/Runner/Info.plist`](../ios/Runner/Info.plist), [`android/app/build.gradle.kts`](../android/app/build.gradle.kts), [`lib/main.dart`](../lib/main.dart)

---

## 1. Runtime permissions

### Android permissions

| Permission | Where declared | When requested | Why |
|---|---|---|---|
| `RECORD_AUDIO` | Injected by the `record` plugin's own `AndroidManifest.xml` (not in `app/src/main/AndroidManifest.xml`) | On first recording attempt | Required to access the device microphone |
| `READ_EXTERNAL_STORAGE` | `app/src/main/AndroidManifest.xml` | On app startup (`_requestStoragePermission()` in `main.dart`) | Read audio files from the configured storage path |
| `WRITE_EXTERNAL_STORAGE` | `app/src/main/AndroidManifest.xml` | On app startup | Write recorded audio files to external storage |
| `MANAGE_EXTERNAL_STORAGE` | `app/src/main/AndroidManifest.xml` (with `tools:ignore="ScopedStorage"`) | On app startup | Broad file access needed for user-selectable storage paths on Android 11+ |
| `INTERNET` | `app/src/main/AndroidManifest.xml` | Implicit — no runtime request | Required for all API calls (Azure, Gemini, Telegram, Better Stack) |

> **Note on `RECORD_AUDIO`:** This permission is **not listed** in the app's own `AndroidManifest.xml`. It is injected via manifest merger from the `record` plugin's library manifest. The permission is still present in the merged final manifest and is requested at runtime by the `AudioRecorderServiceImpl.hasPermission()` check before recording starts.

> **Note on `MANAGE_EXTERNAL_STORAGE`:** This is a special permission on Android 11+ that requires the user to be directed to the system Settings app to grant it. The app uses `permission_handler`'s `requestManageExternalStoragePermission()` for this flow. The `tools:ignore="ScopedStorage"` lint suppression is intentional — the app genuinely requires broad storage access for user-selected recording paths.

### iOS permissions

| Permission | Where declared | When requested | Why |
|---|---|---|---|
| `NSMicrophoneUsageDescription` | `ios/Runner/Info.plist` | On first recording attempt | Access microphone for audio recording |
| `NSPhotoLibraryAddUsageDescription` | `ios/Runner/Info.plist` (if present) | When saving to photo library | Not the primary use case; present as a precaution |

Usage descriptions (the human-readable explanation shown in the system permission dialog) are configured in `ios/Runner/Info.plist`.

### Permission request flow (startup)

`main()` calls `_requestStoragePermission()` before `runApp()`. This function:
1. Calls `permission_handler`'s `Permission.storage.request()` for Android < 13
2. On Android 13+, calls individual media permissions (`READ_MEDIA_AUDIO`, etc.)
3. On Android 11+, requests `MANAGE_EXTERNAL_STORAGE` if storage is needed

Microphone permission is not requested at startup; it is requested lazily on the first recording attempt by `AudioRecorderServiceImpl.hasPermission()`.

---

## 2. File system paths

### Audio recording paths

| Platform | Default path (no user config) | Custom path |
|---|---|---|
| Android | `/storage/emulated/0/Recordings/Hiragana/recordings/` | User-selected directory from Settings (via `file_picker`) |
| iOS | `<NSApplicationSupportDirectory>/Recordings/Hiragana/recordings/` | Same as Android |

The default Android path writes to external storage, making recordings accessible from the Files app and other apps without the app being uninstalled.

The default iOS path writes to the app's sandbox Application Support directory. Files are not accessible from Files app by default.

### Audio filename format

```
YYYYMMDD_HHMMSS.m4a
```

Examples:
- `20241015_143022.m4a` — recorded on October 15, 2024 at 14:30:22

### Backup file path

The backup file used by `restoreAllIfNeeded()` is located at:

| Platform | Path |
|---|---|
| Android | `{configuredStoragePath}/hiragana_backup.json` (or default path) |
| iOS | `<ApplicationDocumentsDirectory>/hiragana_backup.json` |

---

## 3. Android configuration

**File:** [`android/app/src/main/AndroidManifest.xml`](../android/app/src/main/AndroidManifest.xml)

### App element

| Attribute | Value | Notes |
|---|---|---|
| `android:label` | `"Hiragana"` | App name shown in launcher and task switcher |
| `android:icon` | `@mipmap/ic_launcher` | Adaptive icon in `mipmap-*` directories |
| `android:enableOnBackInvokedCallback` | `true` | Enables predictive back gesture (Android 13+) |

### Main activity element

| Attribute | Value | Notes |
|---|---|---|
| `android:launchMode` | `singleTop` | Prevents duplicate instances on launch intent |
| `android:theme` | `@style/LaunchTheme` | Splash screen theme |
| `android:windowSoftInputMode` | `adjustResize` | Keyboard pushes content up (not covered) |

### Build configuration

**File:** [`android/app/build.gradle.kts`](../android/app/build.gradle.kts)

Key settings:

| Setting | Value |
|---|---|
| `compileSdk` | 35 |
| `minSdk` | 21 (Android 5.0) |
| `targetSdk` | 35 |
| `applicationId` | `com.simosfz.hiragana` (verify in file) |
| `versionCode` | 5 (build number) |
| `versionName` | `"1.3.0"` |

---

## 4. iOS configuration

**File:** [`ios/Runner/Info.plist`](../ios/Runner/Info.plist)

### Key entries

| Key | Value |
|---|---|
| `CFBundleDisplayName` | `Hiragana` |
| `CFBundleShortVersionString` | `1.3.0` |
| `CFBundleVersion` | `5` |
| `NSMicrophoneUsageDescription` | (usage description string) |
| `UIRequiredDeviceCapabilities` | `arm64` |
| `UISupportedInterfaceOrientations` | `UIInterfaceOrientationPortrait`, `UIInterfaceOrientationPortraitUpsideDown` |

---

## 5. Orientation locking

**File:** [`lib/main.dart`](../lib/main.dart)

Orientation is locked at startup via:

```dart
SystemChrome.setPreferredOrientations([
  DeviceOrientation.portraitUp,
  DeviceOrientation.portraitDown,
]);
```

This is a runtime lock in addition to the `UISupportedInterfaceOrientations` entry in `Info.plist`. The app never renders in landscape mode.

---

## 6. Edge-to-edge display

**File:** [`lib/main.dart`](../lib/main.dart)

Edge-to-edge display is enabled at startup:

```dart
SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
```

The bottom navigation bar floats above the system navigation bar using appropriate padding. Status bar icons adapt to the active theme (dark icons on light background, light icons on dark background).

---

## 7. Wakelock

**Package:** `wakelock_plus ^1.2.8`  
**File:** `RecordingNotifier` in [`lib/providers/session_providers.dart`](../lib/providers/session_providers.dart)

The screen is kept awake during active recording if `AppSettings.keepScreenAwake` is `true` (default: `true`). The wakelock is acquired on `startRecording()` and released on `stopRecording()` or on any terminal recording state (failure, cancellation).

If `keepScreenAwake` is `false`, the device's normal screen timeout applies during recording. The wakelock is never acquired.

---

## 8. Audio session (iOS)

The `audio_session` package (dependency of `just_audio`) configures the iOS `AVAudioSession` for the correct category when recording or playing back audio. This ensures:
- Recording mutes other audio (uses `AVAudioSessionCategoryRecord`)
- Playback respects the ringer/silent switch (uses `AVAudioSessionCategoryPlayback`)
- Audio interruptions (phone calls, Siri) are handled gracefully

No explicit `audio_session` configuration code is needed in the app — `just_audio` and `record` handle this internally.
