# Hiragana — Android Platform and Permissions

> Android is the only supported and tested platform. Unused iOS and web
> scaffolding has been removed so the repository matches its actual support
> surface.

## 1. Minimum platform

| Setting | Value |
|---|---|
| Android application ID | `com.simos.hiragana` |
| Minimum SDK | API 24 |
| Orientation | Portrait |
| Java compatibility | Java 17 |

Configuration lives in
[`android/app/build.gradle.kts`](../android/app/build.gradle.kts).

## 2. Permissions

Declared in
[`android/app/src/main/AndroidManifest.xml`](../android/app/src/main/AndroidManifest.xml):

| Permission | Purpose |
|---|---|
| `INTERNET` | Azure, Gemini, Telegram, and optional diagnostics |
| `RECORD_AUDIO` | Capture voice notes after runtime consent |

Microphone access is requested by the `record` plugin when recording starts.
Imported audio is selected through Android's system picker. Recordings and JSON
backups stay in the app-specific external directory returned by
`getExternalStorageDirectory()`, which does not require broad storage access.

Hiragana does not request `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, or
`MANAGE_EXTERNAL_STORAGE`. A future user-controlled export should use Android's
Storage Access Framework rather than reintroducing broad permissions.

## 3. Storage layout

The default Android recording location is derived from
`getExternalStorageDirectory()` and organized as:

```text
Hiragana/
├── recordings/
├── transcripts/
└── data/
    ├── sessions.json
    └── statistics.json
```

The `data/` backup is created only when a storage path is configured. Settings
and provider credentials are not included. Because this is app-specific
storage, Android may remove it when the application is uninstalled.

## 4. Native audio splitting

Long-recording splitting uses the method channel:

```text
com.simos.hiragana/audio_split
```

Dart entry point:
[`audio_chunker.dart`](../lib/data/audio/audio_chunker.dart)

Android implementation:
[`AudioSplitHandler.kt`](../android/app/src/main/kotlin/com/simos/hiragana/AudioSplitHandler.kt)

The Kotlin handler uses Android media APIs to divide an audio file into
temporary chunks. Dart transcribes those chunks in order and deletes temporary
files afterward.

This native implementation is the main reason additional platform targets are
not currently included: they would require an equivalent, tested audio-split
implementation.

## 5. Platform roadmap

Adding another platform requires all of the following, not only running
`flutter create` to regenerate scaffolding:

- audio recording and playback validation;
- import and persistence behaviour;
- a native or platform-neutral long-audio splitting implementation;
- permission UX;
- integration and smoke tests in CI;
- an explicit update to the support statement in the README.
