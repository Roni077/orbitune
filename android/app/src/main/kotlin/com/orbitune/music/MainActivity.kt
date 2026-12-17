package com.orbitune.music

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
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
    }
}
