package com.orbitune.music

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var ytSessionChannel: YouTubeSessionChannel? = null
    private var debugLogChannel: DebugLogExportChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.orbitune.music/visualizer",
        ).setStreamHandler(AudioVisualizerChannel(applicationContext))

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.orbitune.music/local_media",
        ).setMethodCallHandler(LocalMediaStoreChannel(applicationContext))

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.orbitune.music/audio_effects",
        ).setMethodCallHandler(AudioEffectsChannel())

        val sessionChannel = YouTubeSessionChannel(applicationContext)
        ytSessionChannel = sessionChannel
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.orbitune.music/yt_session",
        ).setMethodCallHandler(sessionChannel)

        val logChannel = DebugLogExportChannel(applicationContext)
        debugLogChannel = logChannel
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.orbitune.music/debug_log",
        ).setMethodCallHandler(logChannel)
    }

    override fun onDestroy() {
        ytSessionChannel?.dispose()
        ytSessionChannel = null
        debugLogChannel?.dispose()
        debugLogChannel = null
        super.onDestroy()
    }
}
