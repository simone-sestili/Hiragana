# Hiragana — Workflows

> Purpose: document the key operational workflows with step-by-step flows, showing what happens in the code at each stage.

---

## 1. Recording workflow

The recording workflow is orchestrated by [`home_screen.dart`](../lib/ui/screens/home_screen.dart) and [`session_providers.dart`](../lib/providers/session_providers.dart), using `AudioRecorderServiceImpl` from [`audio_recorder_service.dart`](../lib/data/audio/audio_recorder_service.dart).

### 1.1 Start recording

```
USER TAPS MicrophoneButton (idle state)
│
├─▶  recordingProvider.requestPermission()
│      AudioRecorderServiceImpl.hasPermission() → record package
│      If denied → show permission snackbar, stop here
│
├─▶  recordingProvider.startRecording()
│      Determine output path:
│        If settings.storagePath is set → {storagePath}/recordings/{timestamp}.m4a
│        Otherwise               → external storage or app documents /Recordings/Hiragana/
│      AudioRecorderServiceImpl.startRecording(outputPath: ...)
│        Configures: 44.1 kHz, 16-bit, AAC encoder, m4a container
│        Starts duration timer (updates state every second)
│        Starts amplitude polling timer (updates waveform every 100ms)
│
└─▶  UI updates:
       MicrophoneButton → recording state (animated pulse)
       Duration counter appears and ticks up
       WakelockPlus.enable() if keepScreenAwake setting is on
```

### 1.2 Pause and resume

```
USER TAPS MicrophoneButton (recording state) → PAUSE
│
├─▶  AudioRecorderServiceImpl.pauseRecording()
│      record package pauses capture
│      Paused duration tracked (to accurately compute total duration later)
│
└─▶  UI shows pause state:
       MicrophoneButton dims
       "Stop" and "Delete" action buttons appear below the button

USER TAPS MicrophoneButton (paused state) → RESUME
│
└─▶  AudioRecorderServiceImpl.resumeRecording()
       record package resumes capture
       Pause offset committed to _pausedDuration
```

### 1.3 Stop and process

```
USER TAPS "Stop" button (visible when paused)
│
├─▶  WakelockPlus.disable()
├─▶  recordingNotifier.setProcessing()
│      UI shows processing spinner over MicrophoneButton
│
├─▶  recorder.stopRecording()
│      Finalizes the .m4a file on disk
│      Returns AudioRecording (path, duration, file size, etc.)
│
└─▶  _processRecording(recording) — see section 2 below
```

### 1.4 Delete recording (with undo)

```
USER TAPS "Delete" button (visible when paused)
│
├─▶  recorder.stopRecording() — finalizes the file (needed to get a valid AudioRecording)
│
├─▶  _pendingDeleteRecording = recording (stored in screen state)
│
├─▶  UndoToast.show() — 5-second animated countdown toast
│
├─▶  Timer(5 s) → _performActualDeletion(recording)
│      Deletes {filePath} and {filePath}.txt (transcript sidecar if present)
│
│  OR (if user taps "Undo" within 5 s)
└─▶  Timer cancelled
       createSessionFromRecording(recording) → session with status = recording
       sessionsListProvider.addSession(session)
       "Recording restored" snackbar shown
```

---

## 2. Transcription and segmentation pipeline

Triggered by `_processRecording()` in [`home_screen.dart`](../lib/ui/screens/home_screen.dart) immediately after stopping a recording.

```
AudioRecording available
│
├─▶  Session created (status = recording) → added to sessionsListProvider
│
├─▶  Session status → transcribing
│
├─▶  AudioChunker.splitIfNeeded(filePath, duration)
│      If duration ≤ 9 min  → returns [filePath] (no native call)
│      If duration > 9 min  → platform channel 'com.simos.hiragana/audio_split'
│                              splits into N chunks of 9 min + 10 s overlap
│                              returns [chunk1.m4a, chunk2.m4a, ...]
│
├─▶  FOR EACH chunk:
│      AzureTranscriptionService.transcribeSingleFile(chunkPath)
│        POST multipart/form-data to Azure audio/transcriptions endpoint
│        Returns: text, inputTokens, outputTokens
│      Concatenate text parts
│
├─▶  AudioChunker.cleanupChunks(chunkPaths) — delete temp files
│
├─▶  Transcript text written to sidecar file: {recordingPath}.txt
│      (only if writing succeeds; failure is non-fatal)
│
├─▶  Cost estimated: TokenPricingConfig.calculateCost(deploymentName, inputTokens, outputTokens)
│
├─▶  Session updated:
│      status = completed
│      rawTranscription = concatenated text
│      totalTokensUsed = totalInputTokens + totalOutputTokens
│      estimatedCost = calculated above
│      metadata.transcriptPath = sidecar path
│
├─▶  statisticsProvider.addSession(duration, words, inputTokens, outputTokens, cost, provider)
│
├─▶  recordingProvider → idle
│
└─▶  _showTranscriptionResult(text)
       Modal bottom sheet shows the raw transcription to the user
       User can dismiss or navigate to Block Editor (segmentation happens there)
```

**Error path:**
```
transcribeFile() returns Failure
│
├─▶  Session status → failed, errorMessage set
├─▶  recordingProvider → idle
└─▶  Error dialog shown to user with the error message
```

---

## 3. Semantic segmentation workflow

Segmentation is triggered when the user opens a session in the Block Editor, or immediately after transcription if blocks need to be created. The segmenter is [`semantic_segmenter_impl.dart`](../lib/data/services/semantic_segmenter_impl.dart).

```
rawTranscription text available
│
├─▶  IF transcription response includes word-level timestamps:
│      SemanticSegmenterImpl._segmentWithTimestamps(text, timestamps, pauseThreshold=2.0s)
│        Iterate over word timestamps
│        If gap between consecutive words > 2.0 s → start new segment
│        If current segment word count > maxWordsPerBlock (100) → force split
│        If remaining buffer word count < minWordsPerBlock (10) → merge with previous
│
│  ELSE (no timestamps available):
│      SemanticSegmenterImpl._segmentByText(text, targetWordsPerBlock=50)
│        Split on sentence boundaries (.?!) first
│        Accumulate into segments of ~50 words
│        Apply min (10) and max (100) word constraints
│
├─▶  Each segment → SemanticBlock:
│      id = UUID v4
│      sessionId = session.id
│      orderIndex = i
│      rawText = segment.text
│      versions = [BlockVersion(type=original, text=segment.text)]
│      activeVersionIndex = 0
│      status = BlockStatus.raw
│      audioStartTime / audioEndTime = segment timestamps (if available)
│
├─▶  Session updated with blocks list
│
└─▶  IF settings.autoSimplify:
       _autoSimplifyAllBlocks(blocks) — see section 4
```

---

## 4. Block processing workflow (LLM rewriting)

Triggered manually per-block in `BlockEditorScreen`, or automatically for all blocks after segmentation if `autoSimplify` is on. Orchestrated by [`block_providers.dart`](../lib/providers/block_providers.dart).

### 4.1 Single block rewrite

```
User selects a RewriteMode for a block in BlockEditorScreen
│
├─▶  blockProcessingProvider.processBlock(block, mode)
│
├─▶  state → processing (blockId, progress=0)
│
├─▶  LLMRequest built:
│      text = block.currentText (the currently active version's text)
│      mode = selected RewriteMode
│      strength = settings.simplificationStrength (for simplify mode)
│      provider = llmManager.currentProvider
│      model = first model in provider's available list
│
├─▶  state progress → 0.3
│
├─▶  llmManager.processText(request)
│      Dispatches to AzureOpenAIService or GoogleGeminiService
│      POST to chat/completions or generateContent endpoint
│      Returns LLMResponse (processedText, inputTokens, outputTokens, processingTime)
│
├─▶  state progress → 0.8
│
├─▶  BlockVersion created:
│      id = UUID v4
│      text = response.processedText
│      type = _getVersionType(mode)
│      rewriteMode = mode.name
│      provider = response.provider.key
│      model = response.model.modelId
│      inputTokens / outputTokens / processingTimeMs = from response
│
├─▶  SemanticBlock updated:
│      versions = [...existing, newVersion]
│      activeVersionIndex = versions.length - 1  (points to new version)
│      status = BlockStatus.processed
│
├─▶  currentSessionProvider.updateBlock(updatedBlock)
│      sessionsListProvider.updateSession(session with updated block)
│
├─▶  statisticsProvider.addTokenUsage(inputTokens, outputTokens, provider, cost)
│
└─▶  state → idle
```

**Error path:**
```
llmManager.processText() returns Failure
│
├─▶  block.status → BlockStatus.failed, errorMessage set
└─▶  state → error (errorMessage surfaced to UI)
```

### 4.2 Auto-simplify all blocks (after transcription)

```
FOR EACH block in session.blocks:
│
└─▶  blockProcessingProvider.processBlock(block, RewriteMode.simplify)
       (sequential, not parallel — to respect API rate limits)
```

### 4.3 Manual text editing

```
User types directly in the block text field in BlockEditorScreen
│
├─▶  BlockVersion created:
│      type = BlockVersionType.manual
│      text = user-typed text
│      (no provider/model/token fields — manual edit)
│
└─▶  Block updated with new version appended
       activeVersionIndex → new version
```

### 4.4 Version navigation (undo/redo)

```
User taps "previous version" arrow in BlockEditorScreen
│
└─▶  activeVersionIndex decremented (clamped to 0)
       Block saved with updated activeVersionIndex
       UI re-renders with the text of the now-active version

User taps "next version" arrow
│
└─▶  activeVersionIndex incremented (clamped to versions.length - 1)
```

No new `BlockVersion` is created for navigation. The version list is immutable — navigation only moves the pointer.

---

## 5. File upload workflow

An alternative entry point: the user can upload an existing audio file instead of recording.

```
User taps "Upload an audio file" link on HomeScreen (idle state only)
│
├─▶  FilePicker.platform.pickFiles(type: FileType.audio)
│      System file picker opens
│      User selects an audio file
│
├─▶  File copied to recordings directory with a timestamped name
│
├─▶  AudioRecording object constructed from file metadata
│      (duration is read from the file or estimated)
│
└─▶  _processRecording(recording)
       Same transcription pipeline as section 2
```

Source: `_handleFileUpload()` in [`home_screen.dart`](../lib/ui/screens/home_screen.dart).

---

## 6. Session management workflows

### 6.1 Session search and filtering (History screen)

```
User opens History tab
│
├─▶  sessionsListProvider → all sessions (reverse chronological)
│
├─▶  User applies filter (_HistoryFilter):
│      all / favorites / today / thisWeek / thisMonth
│      Filtered in _getFilteredSessions()
│
├─▶  User types in search bar:
│      Query matched against: session.title, session.rawTranscription,
│                             session.tags, block.rawText, block.currentText
│      Case-insensitive substring match
│
└─▶  Filtered + searched list rendered as SessionHistoryCard list
```

Source: [`history_screen.dart`](../lib/ui/screens/history_screen.dart).

### 6.2 Session deletion (with undo)

```
User swipes a session card or taps delete icon
│
├─▶  _pendingDeleteSession = session (stored in screen state)
├─▶  sessionsListProvider.removeSession(session.id) → session removed from UI immediately
├─▶  UndoToast.show() — 5-second countdown
├─▶  Timer(5 s) → LocalStorageService.deleteSession(session.id)
│                   + delete audio file at session.audioFilePath
│
│  OR (user taps Undo within 5 s)
└─▶  Timer cancelled
       sessionsListProvider.addSession(session) → session restored in UI
```

### 6.3 Export and copy

```
User taps "Export" or "Copy all" in BlockEditorScreen action menu
│
├─▶  Export:
│      session.currentText (all block currentText joined with \n\n)
│      Share sheet opened via platform share dialog
│
└─▶  Copy all:
       session.currentText → clipboard
       "Copied" snackbar shown
```

---

## 7. Settings persistence workflow

```
User changes any setting in SettingsScreen
│
├─▶  settingsProvider.updateXxx(value) called
│      State updated synchronously (UI re-renders immediately)
│      _persist() called → LocalStorageService.saveSettings(state)
│        jsonEncode(settings.toJson()) stored at SharedPreferences key 'app_settings'
│
└─▶  IF API credentials changed (Azure or Gemini keys/endpoint):
       transcriptionServiceProvider reconstructed automatically
       (it watches settingsProvider via ref.watch)
       LLM providers reconfigured lazily on next processText() call
```

Settings changes take effect immediately, including API credentials. No restart is required.

---

## 8. App startup workflow

Executed in `main()` in [`main.dart`](../lib/main.dart) before `runApp()`.

```
WidgetsFlutterBinding.ensureInitialized()
│
├─▶  Permission.storage.request() — storage permission on Android
│
├─▶  SystemChrome.setPreferredOrientations([portraitUp, portraitDown])
├─▶  SystemChrome.setEnabledSystemUIMode(edgeToEdge)
│
├─▶  _initializeStorageFolders()
│      Create /Recordings/Hiragana/recordings/ and /transcripts/ directories
│      Uses external storage on Android, app documents directory on iOS
│
├─▶  LocalStorageService.init() → SharedPreferences.getInstance()
│
├─▶  LocalStorageService.restoreAllIfNeeded()
│      If SharedPreferences is empty (e.g. after reinstall):
│        Look for backup file on external storage
│        If found, restore sessions and settings from backup
│
├─▶  Load initial state:
│      getSettings() → AppSettings
│      getAllSessions() → List<TranscriptionSession>
│      getStatistics() → UsageStatistics
│
├─▶  BetterStackLogger.info('APPLICATION INITIALIZATION COMPLETE', ...)
│
└─▶  runApp(ProviderScope(overrides: [pre-loaded state], child: HiraganaApp()))
       No loading spinner needed — all data available before first frame
```

---

## 9. Send to Telegram workflow

Available in two places: the transcription result sheet that appears immediately after a recording is processed, and the session detail sheet opened from the History screen. Implemented in the `_sendToTelegram()` method of each sheet's state class, calling [`telegram_service.dart`](../lib/data/services/telegram_service.dart).

```
User taps "Telegram" button in the transcription result sheet or history detail sheet
│
├─▶  Guard: widget.telegramChatId is null or empty?
│      YES → _telegramError set to "Configura il tuo Telegram Chat ID"
│             Inline error message shown below buttons
│             Stop here
│
├─▶  _sendingTelegram = true  (button shows spinner, "Invio...")
│
└─▶  TelegramService.sendTranscription(chatId, transcription, sessionTitle?, wordCount?, recordedAt?)
       │
       ├─▶  _isConfigured(chatId)
       │      Check TelegramConfig.botToken ≠ placeholder
       │      Check chatId.trim() ≠ empty
       │      Log config status to BetterStack
       │
       ├─▶  _buildPlainDivider(title, wordCount, recordedAt)
       │      Builds plain-text header:
       │        🎙️  ひらがな  ·  nuovo pensiero catturato ✨
       │        ━━━━━━━━━━━━━━━━━━━━━━━━
       │        📌  <session title>
       │        📅  DD/MM/YYYY  HH:MM
       │        🔤  N parole
       │        ━━━━━━━━━━━━━━━━━━━━━━━━
       │
       ├─▶  _sendMessage(chatId, dividerText, parseMode: null)
       │      POST https://api.telegram.org/bot{token}/sendMessage
       │      Body: { chat_id, text }  (no parse_mode field)
       │      On DioException → log telegramError (Telegram's response body), return false
       │
       ├─▶  _splitText(transcription)
       │      If ≤ 4 096 chars → single-element list
       │      Otherwise → walk back from 4 096-char boundary to nearest whitespace
       │
       └─▶  FOR EACH chunk:
              _sendMessage(chatId, chunk, parseMode: null)
              Log chunk index and length to BetterStack

On return from TelegramService.sendTranscription():
│
├─▶  true (all messages delivered):
│      _telegramSent = true  (button turns green, "Inviato!" for 2 s)
│      HapticFeedback.mediumImpact()
│
└─▶  false (any message failed):
       _telegramError set to "Invio fallito. Controlla la connessione."
       Inline error message shown below buttons
```

**Inline error placement:** errors are displayed as a small red text row inside the sheet (below the buttons), not as a snackbar. Snackbars are hidden behind modal overlays, making them invisible to the user.

**Settings dependency:** `AppSettings.telegramChatId` is read from the Riverpod `settingsProvider` at the moment the sheet opens and passed as a constructor parameter (`telegramChatId`). It is not watched reactively inside the sheet. If the user sets the chat ID while the sheet is open, they need to close and reopen it.

