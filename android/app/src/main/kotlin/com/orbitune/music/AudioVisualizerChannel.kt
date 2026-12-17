package com.orbitune.music

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.audiofx.Visualizer
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.EventChannel
import kotlin.math.hypot
import kotlin.math.min

/**
 * Streams 24 normalized FFT magnitude bars (`0.0..1.0`) from Android's
 * [Visualizer] when `RECORD_AUDIO` permission is granted, and shuts down
 * cleanly when cancelled or unavailable.
 */
class AudioVisualizerChannel(
    private val context: Context,
) : EventChannel.StreamHandler {

    private var visualizer: Visualizer? = null
    private var eventSink: EventChannel.EventSink? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        val sessionId = (arguments as? Map<*, *>)?.get("audioSessionId") as? Int ?: 0
        if (sessionId <= 0) {
            return
        }

        val hasPermission = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO,
        ) == PackageManager.PERMISSION_GRANTED
        if (!hasPermission) {
            return
        }

        attachVisualizer(sessionId)
    }

    override fun onCancel(arguments: Any?) {
        releaseVisualizer()
        eventSink = null
    }

    private fun attachVisualizer(sessionId: Int) {
        releaseVisualizer()
        try {
            val captureSizeRange = Visualizer.getCaptureSizeRange()
            val captureSize = min(256, captureSizeRange[1]).coerceAtLeast(captureSizeRange[0])
            val maxRate = Visualizer.getMaxCaptureRate()

            val instance = Visualizer(sessionId).apply {
                this.captureSize = captureSize
                setDataCaptureListener(
                    object : Visualizer.OnDataCaptureListener {
                        override fun onWaveFormDataCapture(
                            visualizer: Visualizer?,
                            waveform: ByteArray?,
                            samplingRate: Int,
                        ) = Unit

                        override fun onFftDataCapture(
                            visualizer: Visualizer?,
                            fft: ByteArray?,
                            samplingRate: Int,
                        ) {
                            if (fft == null || fft.size < 4) return
                            val bands = computeBands(fft, 24)
                            mainHandler.post {
                                eventSink?.success(bands)
                            }
                        }
                    },
                    min(maxRate, 20000),
                    false,
                    true,
                )
                enabled = true
            }
            visualizer = instance
        } catch (_: Throwable) {
            releaseVisualizer()
        }
    }

    private fun computeBands(fft: ByteArray, barCount: Int): List<Double> {
        val bins = fft.size / 2
        if (bins <= 1) {
            return List(barCount) { 0.0 }
        }
        val result = ArrayList<Double>(barCount)
        for (bar in 0 until barCount) {
            val startBin = 1 + (bar * (bins - 1)) / barCount
            val endBin = (1 + ((bar + 1) * (bins - 1)) / barCount).coerceAtLeast(startBin + 1)
            var sum = 0.0
            var count = 0
            for (bin in startBin until min(endBin, bins)) {
                val real = fft[2 * bin].toDouble()
                val imag = fft[2 * bin + 1].toDouble()
                sum += hypot(real, imag)
                count++
            }
            val avg = if (count > 0) sum / count else 0.0
            result.add((avg / 64.0).coerceIn(0.05, 1.0))
        }
        return result
    }

    private fun releaseVisualizer() {
        try {
            visualizer?.enabled = false
            visualizer?.release()
        } catch (_: Throwable) {
            // Ignore release errors on OEM audio stacks.
        } finally {
            visualizer = null
        }
    }
}
