# Flutter / Dart style

> Purpose: house constraints for the Flutter app. Standard Dart idiom is assumed known; only what is specific to this repository is written down.
> Source files: [`lib/`](../../lib/), [`analysis_options.yaml`](../../analysis_options.yaml), [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)

---

## Toolchain

Flutter `3.50.2` (pinned in CI and `release.yml`), Dart `^3.10.8`, Java 17 for the Android build. The
UI uses the `material_ui` and `cupertino_ui` packages that Flutter 3.50 split out of the SDK, not the
old `package:flutter/material.dart` import path.

```bash
flutter pub get
flutter test test/data/note_sender_test.dart   # one file while iterating
dart format lib test                           # CI runs the same scope with --set-exit-if-changed
flutter analyze --fatal-infos                  # infos fail CI too, not only warnings
```

Lint set in force: `package:flutter_lints/flutter.yaml`, with no custom rules. A new `// ignore:` needs
a comment saying why.

## Layering

Dependencies point inward: `ui` → `providers` → `domain` ← `data`. Details and diagram:
[`docs/02-architecture.md`](../02-architecture.md).

- `lib/domain/` is pure Dart: no `package:flutter`, no `dart:io`, no platform channel. It holds
  entities, repository and service contracts, and nothing that touches disk or network.
- Every disk, network and platform call lives in `lib/data/`. A widget never calls Dio, `SharedPreferences`
  or a `MethodChannel`.
- Fallible operations return `Result<T, E>` from `lib/core/utils/result.dart` with a typed error from
  `app_error.dart`; they do not throw across a layer boundary.
- Each folder exposes a barrel file (`entities.dart`, `services.dart`, `screens.dart`, …). A new file is
  exported from its folder's barrel in the same change.

## State management

Riverpod (`flutter_riverpod` 3.x) only. Providers live in `lib/providers/`, grouped by concern
(`session_`, `block_`, `settings_`, `statistics_`, `service_`). A new screen reads state through a
provider even when `setState` would be shorter locally: mixing approaches fragments how state is
tested and disposed. Every mutation is persisted immediately; there is no explicit save action.

## Native Android code

The only platform channel is `com.simos.hiragana/audio_split`, declared three times that must stay in
sync: `lib/data/audio/audio_chunker.dart`, `MainActivity.kt` and `AudioSplitHandler.kt` under
`android/app/src/main/kotlin/com/simos/hiragana/`. Permissions live in
`android/app/src/main/AndroidManifest.xml` and are requested at runtime through `permission_handler`;
adding one means touching both, or the app fails only on a device. Android is the only supported
platform — do not re-add `ios/` or `web/` scaffolding.

## Assets

Assets are declared by folder in `pubspec.yaml` (`assets/`); a file outside it fails at runtime, not at
build.

## Tests

- Mirror the source layer: `test/domain`, `test/data`, `test/core`, `test/ui`.
- Build entities through the helpers in `test/support/fixtures.dart` instead of inline constructors.
- CI fails below 25 % line coverage (`flutter test --coverage`, read from `coverage/lcov.info`). New
  logic ships with its test; the baseline is meant to ratchet up, never down.
