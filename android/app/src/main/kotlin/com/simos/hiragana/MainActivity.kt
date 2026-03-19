package com.simos.hiragana

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var audioSplitHandler: AudioSplitHandler? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        audioSplitHandler = AudioSplitHandler()
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.simos.hiragana/audio_split")
            .setMethodCallHandler(audioSplitHandler)
    }

    override fun onDestroy() {
        audioSplitHandler?.dispose()
        super.onDestroy()
    }
}
