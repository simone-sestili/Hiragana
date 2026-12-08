# Hiragana — Screens and Navigation

> Purpose: describe every screen in the app — its visual elements, user interactions, navigation triggers, and relevant provider dependencies.
> Source files: [`lib/ui/screens/`](../lib/ui/screens/), [`lib/ui/navigation/`](../lib/ui/navigation/), [`lib/ui/widgets/`](../lib/ui/widgets/)

---

## 1. Navigation structure

Hiragana uses a **bottom navigation bar** with an `IndexedStack`. The four tabs are always mounted and retain their scroll position and state when switching. A fifth screen (`BlockEditorScreen`) is pushed onto the navigator from both the Record and History tabs.

```
  ┌──────────────────────────────────────┐
  │         HiraganaApp                  │
  │                                      │
  │  ┌──────────────────────────────┐    │
  │  │   AppNavigation (shell)      │    │
  │  │                              │    │
  │  │  ┌─ IndexedStack ──────────┐ │    │
  │  │  │  Tab 0: HomeScreen      │ │    │
  │  │  │  Tab 1: HistoryScreen   │ │    │
  │  │  │  Tab 2: StatisticsScreen│ │    │
  │  │  │  Tab 3: SettingsScreen  │ │    │
  │  │  └─────────────────────────┘ │    │
  │  │                              │    │
  │  │  [●] [ ] [ ] [ ]  ← Nav bar │    │
  │  └──────────────────────────────┘    │
  │                                      │
  │  ↑ Navigator.push                    │
  │  BlockEditorScreen  (pushed route)   │
  └──────────────────────────────────────┘
```

### Navigation flow diagram

```
HomeScreen ──tap session card──► BlockEditorScreen ──pop──► HomeScreen
HistoryScreen ──tap session card──► BlockEditorScreen ──pop──► HistoryScreen
```

No named routes. Navigation is done via `Navigator.push` with `MaterialPageRoute`.

---

## 2. AppNavigation shell

**File:** [`lib/ui/navigation/app_navigation.dart`](../lib/ui/navigation/app_navigation.dart)

A `ConsumerStatefulWidget` that holds the `_selectedIndex` state and renders the bottom nav bar.

### Visual elements

- Pill-shaped floating bottom navigation bar, positioned above the system nav bar
- 4 tabs with icons and labels: Record (mic), History (list), Stats (bar chart), Settings (gear)
- Active tab indicator: colored fill on the pill
- Theme: uses `AppColors` for active/inactive colors

### Behavior

| Action | Result |
|---|---|
| Tap a tab | Sets `_selectedIndex`, triggers `HapticFeedback.selectionClick()` |
| Switch tabs | `IndexedStack` shows the corresponding screen; previous screens remain mounted |
| Press system back | Default behavior (exits app from bottom-level; navigates back from pushed screens) |

### Provider dependencies

None — the navigation shell reads no providers directly.

---

## 3. HomeScreen — Record tab (Tab 0)

**File:** [`lib/ui/screens/home_screen.dart`](../lib/ui/screens/home_screen.dart)

The primary screen. The user spends most active time here.

### Layout (top to bottom)

1. **Tips carousel** — Animated horizontal carousel of usage tips, auto-scrolls. Shown only when idle and no sessions exist, or as a persistent header.
2. **Microphone button** — Large central button with ripple and pulse animation during recording. Shows elapsed recording time while active.
3. **Recent sessions list** — Scrollable list of `SessionHistoryCard` widgets showing the most recent sessions (latest 5 or all, configurable). Shows title, date, status chip, word count, duration.

### State and provider dependencies

| Provider | Usage |
|---|---|
| `recordingProvider` | Read to determine button state (idle / recording / paused / processing) |
| `sessionsListProvider` | Read to populate the recent sessions list |
| `settingsProvider` | Read for `keepScreenAwake`, `hapticFeedbackEnabled`, `storagePath` |
| `recordingProvider.notifier` | Called to start / stop / pause recording |

### User interactions

| Interaction | Action |
|---|---|
| Tap microphone button (idle) | Checks microphone + storage permission → starts recording → `wakelock_plus` acquired if setting enabled |
| Tap microphone button (recording) | Stops recording → triggers transcription pipeline |
| Long-press microphone button (recording) | Pauses recording |
| Tap microphone button (paused) | Resumes recording |
| Tap session card | Pushes `BlockEditorScreen` with the selected session |
| Swipe session card (left) | Soft-deletes session with 5-second undo toast; commits delete if toast expires |
| Tap undo (toast) | Cancels pending delete, restores session card |

### Recording states (from `LiveRecordingState`)

```
idle ──tap──► recording ──tap──► [processing: transcribing] ──► [processing: segmenting] ──► idle
              │
              └─ long press ──► paused ──tap──► recording
```

---

## 4. HistoryScreen — History tab (Tab 1)

**File:** [`lib/ui/screens/history_screen.dart`](../lib/ui/screens/history_screen.dart)

Shows all sessions with search and filter capabilities.

### Layout (top to bottom)

1. **Search bar** — Text input that filters sessions by title, raw transcription text, and tags
2. **Filter chips** — Horizontal scrollable row of chips: All / Favorites / Today / This week / This month
3. **Sessions list** — Full scrollable list of `SessionHistoryCard` widgets matching current filter

### State and provider dependencies

| Provider | Usage |
|---|---|
| `sessionsListProvider` | Read to render all sessions |
| `sessionsListProvider.notifier` | Called on delete |

### Local state

| Variable | Type | Purpose |
|---|---|---|
| `_searchQuery` | `String` | Current search text |
| `_selectedFilter` | `SessionFilter` enum | Currently active filter chip |
| `_pendingDeletes` | `Map<String, Timer>` | Sessions soft-deleted, timer pending before committing |

### User interactions

| Interaction | Action |
|---|---|
| Type in search bar | Filters session list in real time |
| Tap filter chip | Applies date/favorite filter; combines with active search query |
| Tap session card | Pushes `BlockEditorScreen` with the selected session |
| Swipe session card (left) | Soft-deletes with 5-second undo toast |
| Tap undo (toast) | Restores session |

---

## 5. BlockEditorScreen — pushed route

**File:** [`lib/ui/screens/block_editor_screen.dart`](../lib/ui/screens/block_editor_screen.dart)

The primary editing surface. Opened via `Navigator.push` from both HomeScreen and HistoryScreen. Receives a `TranscriptionSession` as argument.

### Layout (top to bottom)

1. **AppBar**
   - Back button (pops navigator)
   - Session title (editable — tap to rename)
   - Raw / Simplified toggle button (switch between `rawTranscription` view and blocks view)
   - "Simplify all" button (processes all unprocessed blocks in sequence)
   - Overflow popup menu: Export, Copy all, Regenerate all

2. **Linear progress bar** — appears at the top during active AI processing. Shows `BlockProcessingState.progress` (0.0–1.0).

3. **Session header chips** — duration chip, word count chip, date chip. Non-interactive.

4. **Blocks list** — Scrollable `ListView` of `SemanticBlockCard` widgets

5. **FAB** — "Process" button opens a bottom sheet / dialog to select `RewriteMode`

### SemanticBlockCard features

Each card shows one `SemanticBlock`:

| Element | Description |
|---|---|
| Block text | Shows current active `BlockVersion` text |
| Version navigation | Back/Forward arrows to browse version history |
| Version type chip | Label for current version type (e.g. "simplified", "original") |
| Rewrite button | Tap to queue this block for AI processing with the selected mode |
| Copy button | Copies block text to clipboard |
| Edit button | Opens inline text editor (creates a `manual` BlockVersion on save) |

### State and provider dependencies

| Provider | Usage |
|---|---|
| `currentSessionProvider` | Read to get the displayed session |
| `blockProcessingProvider` | Read for progress bar visibility and per-block loading indicator |
| `blockProcessingProvider.notifier` | Called to trigger block AI processing |
| `showRawTextProvider` | Read to toggle raw view |
| `showRawTextProvider.notifier` | Called on toggle button press |
| `sessionsListProvider.notifier` | Called when a block version is saved or deleted |
| `settingsProvider` | Read for `selectedProvider`, `simplificationStrength` |

### User interactions

| Interaction | Action |
|---|---|
| Tap raw/simplified toggle | Updates `showRawTextProvider` |
| Tap "Simplify all" | Queues all blocks for AI rewriting with default mode |
| Tap "Process" FAB | Opens mode selector bottom sheet; queues selected blocks |
| Tap block rewrite button | Triggers AI rewrite for that block |
| Tap block version arrow (back/forward) | Navigates block version history |
| Long-press block text | Select text for manual copy |
| Tap block edit button | Opens inline editor; saves as `manual` BlockVersion |
| Tap "Copy all" in menu | Copies all processed block texts to clipboard |
| Tap "Export" in menu | Opens system share sheet with session content |
| Tap "Regenerate all" in menu | Re-runs AI on all blocks using current mode |

---

## 6. StatisticsScreen — Stats tab (Tab 2)

**File:** [`lib/ui/screens/statistics_screen.dart`](../lib/ui/screens/statistics_screen.dart)

Shows aggregate usage data and cost trends, either for all time or for one month. The subtitle under the title names the period shown.

### Layout (top to bottom)

1. **Overview section** — 2×2 grid of `StatCard` widgets: Total recording time, Total sessions, Total words, Total blocks

2. **Token Usage section** — Line chart (`fl_chart`) showing token usage over time (daily/weekly). Toggle between views.

3. **Trends section** — Summary cards: most-used rewrite mode, average tokens/minute, average words/session

4. **Cost Breakdown section** — Per-provider cost cards: Azure OpenAI estimated cost, Google Gemini estimated cost, total cost

### State and provider dependencies

| Provider | Usage |
|---|---|
| `periodStatisticsProvider` | Read for all stats of the selected period |
| `statisticsPeriodProvider` | Selected month (`null` = all time) |
| `statisticsProvider` | Read for the months listed in the period picker |
| `providerBreakdownProvider` | Read for per-provider output-token split |

### User interactions

| Action | Result |
|---|---|
| Tap the calendar icon | Bottom sheet listing "All time" and every month with recorded usage, newest first; picking one filters the whole screen |

---

## 7. SettingsScreen — Settings tab (Tab 3)

**File:** [`lib/ui/screens/settings_screen.dart`](../lib/ui/screens/settings_screen.dart)

All user-configurable settings. Organized in sections.

### Sections and controls

| Section | Controls |
|---|---|
| **Appearance** | Theme selector: System / Dark / Light (segmented button) |
| **AI Providers** | Provider selector (Azure / Gemini). Azure fields: API key, endpoint URL, deployment name, API version. Gemini fields: API key. |
| **Notifications** | Telegram chat ID text field. Campfire Notes computers: a list of name + send URL pairs, with add and remove. |
| **Processing** | Simplification strength slider (Light 1 — Strong 3). Auto-simplify toggle. |
| **Recording** | Storage path selector (via `file_picker`). High quality audio toggle. |
| **Other** | Haptic feedback toggle. Keep screen awake toggle. |
| **About** | App version (from `package_info_plus`). |

### State and provider dependencies

| Provider | Usage |
|---|---|
| `settingsProvider` | Read for all current settings values |
| `settingsProvider.notifier` | Called on every control change |

### Key behaviors

- Azure endpoint input: trailing slashes are stripped on save (`updateAzureConfig` trims whitespace and removes trailing `/`).
- API keys: displayed as password fields (obscure text) with a show/hide toggle.
- Storage path: opens the platform file picker; only the directory path is saved.
- All changes are persisted immediately on each control interaction. No "Save" button.

---

## 8. Reusable widgets

### `SessionHistoryCard`

**File:** [`lib/ui/widgets/session_history_card.dart`](../lib/ui/widgets/session_history_card.dart)

Used in: HomeScreen (recent sessions), HistoryScreen (full list).

Displays: session title, date, status chip (`SessionStatus`), duration, word count, favorite icon.

Supports: tap to open, swipe-left to soft-delete.

### `SemanticBlockCard`

**File:** [`lib/ui/widgets/semantic_block_card.dart`](../lib/ui/widgets/semantic_block_card.dart)

Used in: BlockEditorScreen only.

Shows one `SemanticBlock` with its current active `BlockVersion`. Contains inline version navigation, rewrite trigger, copy, and manual edit.

### `UndoToast`

**File:** [`lib/ui/widgets/undo_toast.dart`](../lib/ui/widgets/undo_toast.dart)

Animated overlay that appears at the bottom of the screen after a soft delete. Contains a progress bar showing time remaining (5 seconds). Shows an "Undo" button. Auto-dismisses and commits the delete when the timer expires.

### `MicrophoneButton`

**File:** [`lib/ui/widgets/microphone_button.dart`](../lib/ui/widgets/microphone_button.dart)

The large central recording button on HomeScreen. Animated via `flutter_animate`. Shows pulse animation during active recording. Renders different icon/color states for: idle, recording, paused, processing.
