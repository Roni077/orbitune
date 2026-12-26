package com.orbitune.music

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var ytSessionChannel: YouTubeSessionChannel? = null
    private var ytSessionMethodChannel: MethodChannel? = null
    private var debugLogChannel: DebugLogExportChannel? = null
    private var debugLogMethodChannel: MethodChannel? = null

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
        ytSessionMethodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.orbitune.music/yt_session",
        ).also { it.setMethodCallHandler(sessionChannel) }

        val logChannel = DebugLogExportChannel(applicationContext)
        debugLogChannel = logChannel
        debugLogMethodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.orbitune.music/debug_log",
        ).also { it.setMethodCallHandler(logChannel) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ytSessionMethodChannel?.setMethodCallHandler(null)
        ytSessionMethodChannel = null
        ytSessionChannel?.dispose()
        ytSessionChannel = null
        debugLogMethodChannel?.setMethodCallHandler(null)
        debugLogMethodChannel = null
        debugLogChannel?.dispose()
        debugLogChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
