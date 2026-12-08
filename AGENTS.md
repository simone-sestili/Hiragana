# Hiragana — Agent Instructions

<!--
  Agent brief.
  Budget: 150 lines target, 200 hard ceiling. Comments like this one are stripped before the
  file reaches an agent's context, so they are free — use them for notes to humans only.
  Depth belongs in docs/. This file routes; it does not explain.
-->

## What this is

Hiragana is an Android-only Flutter app (Flutter 3.50.2) that records long voice notes, transcribes them
with Azure OpenAI, splits the transcript into semantic blocks and lets each block be rewritten by an
LLM (Azure OpenAI or Gemini) as a new version. There is no Hiragana backend: the app runs on the
user's phone and calls the providers directly with credentials the user types into Settings. Flutter
3.50 moved Material and Cupertino out of the SDK — imports come from `package:material_ui/material_ui.dart`
and `cupertino_ui`, not the `package:flutter/material.dart` you may have trained on.

## Commands

```bash
flutter pub get
flutter run                                    # add --dart-define-from-file=config/runtime.local.json for Telegram / Better Stack
dart format lib test                           # CI runs this scope with --output=none --set-exit-if-changed
flutter analyze --fatal-infos                  # infos fail CI, not only warnings
flutter test test/data/note_sender_test.dart   # single file — prefer it while iterating
flutter test --coverage                        # CI fails below 25 % line coverage
flutter build apk --debug --no-pub
```

Everything runs locally. Release builds are CI-only: they need signing secrets that never reach this machine.

## Golden rules

- **IMPORTANT: never commit or print secrets.** Off-limits: `keys/` (`keytool.md` holds a keystore password in
  plaintext), `android/key.properties`, `*.jks`, `config/*.json` other than `runtime.example.json`, and
  `lib/core/constants/telegram_config.dart` (legacy, gitignored). Don't open them unless asked.
- **IMPORTANT: git writes are limited to local commits.** Reading (`status`, `diff`, `log`, `show`, `branch`)
  is free; `add` of the files you changed and `commit` are allowed once a change is complete and its checks
  pass. `push`, `merge`, `rebase`, `reset`, `stash` and tags only when the owner asks for that operation,
  and the permission covers that operation alone. A push to `main` starts CI and an automatic release.
- **Never edit `version:` in `pubspec.yaml`.** The Release workflow owns it and derives the bump from
  Conventional Commit types since the last `v*` tag: `feat` → minor, `fix`/`perf`/`revert` → patch, `type!:`
  or a `BREAKING CHANGE:` footer → major, `build`/`chore`/`ci`/`docs`/`refactor`/`style`/`test` → no release.
  Choosing the commit type is therefore the version decision — a user-visible fix typed `chore` ships nothing.
- **There is no `CHANGELOG.md`; the commit subject is the changelog.** Release notes are generated from
  subjects, so write one product-level line (what changed, why when not obvious); file-level only for purely
  technical commits. Longer reasoning goes in `docs/`.
- **Respect the layers:** `domain/` is pure Dart (no Flutter, `dart:io` or platform imports); every disk,
  network and platform call lives in `data/`; the UI holds no business logic; state is Riverpod only. Fallible
  operations return `Result<T, E>`, they do not throw across a layer. Detail:
  [`docs/conventions/flutter-style.md`](docs/conventions/flutter-style.md).
- **The raw transcript is never rewritten.** Every rewrite is appended as a new block version so earlier
  states stay reachable.
- **Remote diagnostics carry no content.** Events may hold names, timings, counts, provider names and status
  codes — never transcript text, prompts, keys, endpoints, chat IDs, paths or exception messages. Go through
  `TelemetrySanitizer`.
- **Think before coding — no silent assumptions.** State the assumption you act on; when a request reads two
  ways, lay out both and ask; when something is unclear, name it instead of coding around it; if a simpler
  approach than the requested one exists, say so first.
- **Write the minimum code that solves the request.** No feature beyond the ask, no abstraction for
  single-use code, no configurability nobody requested, no handling for a case that cannot occur. If 200
  lines could be 50, rewrite. The layered structure and barrel files are the house shape, not
  overengineering: follow them.
- **Change only what the request needs — every changed line traces to it.** No drive-by refactor, comment or
  formatting change; match the existing style. Remove imports and symbols **your** change orphaned;
  pre-existing dead code and unrelated bugs are reported in a line, not fixed or deleted unasked.
- **Changes are atomic, comments are brief.** One change, one concern. Comments are in English (as all of
  `lib/`) and say *why* in a line. A structural decision (new service contract, channel, data-flow change)
  earns a slightly wider note next to the code, still contained; anything longer goes in `docs/`.
- **Close every file change with a commit proposal.** One block per commit — heading `N · type(scope): subject`,
  an optional body paragraph, then its files in a fenced block, one path per line. No table. After the
  proposal you may run it as local commits; never push.
  - Atomic: one logical change per commit, with its docs, never mixed with another concern.
  - Message: Conventional Commits, imperative, short. A simple change is the title only; one that needs
    explaining adds a one- or two-line body.
  - Files: wildcards (`*`, `**`) may group paths, but only when they match files of that commit alone.

## Where to look

`docs/` is the source of truth. When a rule here and a document disagree, the document wins — and the rule
here gets fixed.

| Need | Go to |
|---|---|
| What is the product, who uses it, what do the terms mean? | [`docs/01-project-context.md`](docs/01-project-context.md) |
| How are layers, providers and dependencies wired? | [`docs/02-architecture.md`](docs/02-architecture.md) |
| What does each screen do, how does navigation work? | [`docs/03-screens-and-navigation.md`](docs/03-screens-and-navigation.md) |
| How are sessions, blocks, versions and stats stored? | [`docs/04-data-model.md`](docs/04-data-model.md) |
| What does a feature do, and what are its limits? | [`docs/05-features.md`](docs/05-features.md) |
| How do Azure, Gemini, Telegram, Campfire, Better Stack work? | [`docs/06-integrations.md`](docs/06-integrations.md) |
| Which permissions and native Android code exist? | [`docs/07-permissions-and-platform.md`](docs/07-permissions-and-platform.md) |
| Which settings and build-time values exist, how is the version released? | [`docs/08-configuration.md`](docs/08-configuration.md) |
| House Dart/Flutter rules, tests, native channel | [`docs/conventions/flutter-style.md`](docs/conventions/flutter-style.md) |
| Known trade-offs, license terms | [`README.md`](README.md) |

## Boundaries

- ✅ Always: run `dart format lib test`, `flutter analyze --fatal-infos` and `flutter test` before committing ·
  export new files from their folder's barrel · give every commit a Conventional Commit subject
- ⚠️ Ask first: a new dependency in `pubspec.yaml` · changes to `.github/workflows/` or
  `.github/scripts/conventional-release.sh` · a new Android permission in `AndroidManifest.xml` · changing
  the persisted JSON shape of sessions or settings (it lives on users' devices) · the `audio_split` channel
- 🚫 Never: commit anything listed in the first golden rule · edit `version:` in `pubspec.yaml` · push or
  force-push · hand-edit `build/`, `coverage/`, `.dart_tool/` or `.flutter-plugins-dependencies` · re-add
  `ios/` or `web/` scaffolding (Android is the only supported platform)

## Done means

`dart format`, `flutter analyze --fatal-infos` and `flutter test --coverage` all exit 0 with coverage still
≥ 25 %. Tests do not exercise recording, the native `audio_split` channel or provider calls: for a change
there, say whether you ran it on an emulator or device.

## Correction loop

When a mistake happens because this file was unclear, add one line here — immediately, not later.
When a rule stops earning its place, delete it. Keep this file under 150 lines; prune before adding.
