package com.orbitune.music

import android.media.audiofx.BassBoost
import android.media.audiofx.DynamicsProcessing
import android.media.audiofx.Virtualizer
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs

/**
 * Controls native Android DSP audio effects attached to ExoPlayer's active
 * `audioSessionId`:
 * - API 28+ (`Build.VERSION_CODES.P`): 10-band [DynamicsProcessing] EQ + treble
 *   adjustment + stereo L/R balance (`inputGain`).
 * - API 24+: [BassBoost] and [Virtualizer] strength (`0..1000`).
 */
class AudioEffectsChannel : MethodChannel.MethodCallHandler {

    private var boundSessionId: Int = 0
    private var dynamicsProcessing: DynamicsProcessing? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null

    private val centerFrequenciesHz = floatArrayOf(
        31f,
        62f,
        125f,
        250f,
        500f,
        1000f,
        2000f,
        4000f,
        8000f,
        16000f,
    )

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getCapabilities" -> {
                result.success(
                    mapOf(
                        "supportsDynamicsProcessing" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P),
                        "supportsBassBoost" to true,
                        "supportsVirtualizer" to true,
                        "supportsBalance" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P),
                        "bandFrequenciesHz" to centerFrequenciesHz.map { it.toInt() },
                    ),
                )
            }

            "attachSession" -> {
                val sessionId = call.argument<Int>("audioSessionId") ?: 0
                if (sessionId > 0) {
                    ensureAttached(sessionId)
                }
                result.success(boundSessionId)
            }

            "applyConfig" -> {
                val sessionId = call.argument<Int>("audioSessionId") ?: 0
                val enabled = call.argument<Boolean>("enabled") ?: false
                val rawBands = call.argument<List<*>>("bandsDb") ?: emptyList<Double>()
                val bandsDb = rawBands.mapNotNull { (it as? Number)?.toFloat() }
                val bassStrength = (call.argument<Number>("bassBoost")?.toInt() ?: 0).coerceIn(0, 1000)
                val virtualizerStrength = (call.argument<Number>("virtualizer")?.toInt() ?: 0).coerceIn(0, 1000)
                val trebleDb = (call.argument<Number>("trebleDb")?.toFloat() ?: 0f).coerceIn(-12f, 12f)
                val balance = (call.argument<Number>("balance")?.toFloat() ?: 0f).coerceIn(-1f, 1f)

                if (sessionId > 0) {
                    ensureAttached(sessionId)
                    applyToEffects(
                        enabled = enabled,
                        bandsDb = bandsDb,
                        bassStrength = bassStrength,
                        virtualizerStrength = virtualizerStrength,
                        trebleDb = trebleDb,
                        balance = balance,
                    )
                }
                result.success(null)
            }

            "disposeEffects" -> {
                releaseEffects()
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    private fun ensureAttached(sessionId: Int) {
        if (boundSessionId == sessionId &&
            (bassBoost != null || virtualizer != null || dynamicsProcessing != null)
        ) {
            return
        }
        releaseEffects()
        boundSessionId = sessionId

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            try {
                val config = DynamicsProcessing.Config.Builder(
                    DynamicsProcessing.VARIANT_FAVOR_FREQUENCY_RESOLUTION,
                    2,
                    true,
                    centerFrequenciesHz.size,
                    false,
                    0,
                    false,
                    0,
                    false,
                ).build()
                for (i in centerFrequenciesHz.indices) {
                    val band = config.getChannelByChannelIndex(0).preEq.getBand(i)
                    band.cutoffFrequency = centerFrequenciesHz[i]
                    band.isEnabled = true
                }
                dynamicsProcessing = DynamicsProcessing(0, sessionId, config)
            } catch (_: Throwable) {
                dynamicsProcessing = null
            }
        }

        try {
            bassBoost = BassBoost(0, sessionId)
        } catch (_: Throwable) {
            bassBoost = null
        }

        try {
            virtualizer = Virtualizer(0, sessionId)
        } catch (_: Throwable) {
            virtualizer = null
        }
    }

    private fun applyToEffects(
        enabled: Boolean,
        bandsDb: List<Float>,
        bassStrength: Int,
        virtualizerStrength: Int,
        trebleDb: Float,
        balance: Float,
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val dp = dynamicsProcessing
            if (dp != null) {
                try {
                    dp.enabled = enabled
                    if (enabled) {
                        val eq = DynamicsProcessing.Eq(true, true, centerFrequenciesHz.size)
                        for (i in centerFrequenciesHz.indices) {
                            val base = bandsDb.getOrElse(i) { 0f }
                            val trebleWeight = when (i) {
                                7 -> 0.45f
                                8 -> 0.75f
                                9 -> 1.0f
                                else -> 0f
                            }
                            val gain = (base + trebleDb * trebleWeight).coerceIn(-15f, 15f)
                            val band = DynamicsProcessing.EqBand(true, centerFrequenciesHz[i], gain)
                            eq.setBand(i, band)
                        }
                        dp.setPreEqAllChannelsTo(eq)

                        // Stereo L/R balance via channel input gain attenuation (dB).
                        val leftDb = if (balance > 0f) -24f * balance else 0f
                        val rightDb = if (balance < 0f) -24f * abs(balance) else 0f
                        dp.setInputGainbyChannel(0, leftDb)
                        dp.setInputGainbyChannel(1, rightDb)
                    }
                } catch (_: Throwable) {
                    // Ignore OEM DynamicsProcessing errors.
                }
            }
        }

        try {
            bassBoost?.let { bb ->
                bb.enabled = enabled && bassStrength > 0
                if (bb.strengthSupported && enabled) {
                    bb.setStrength(bassStrength.toShort())
                }
            }
        } catch (_: Throwable) {
            // Ignore unsupported BassBoost HAL errors.
        }

        try {
            virtualizer?.let { virt ->
                virt.enabled = enabled && virtualizerStrength > 0
                if (virt.strengthSupported && enabled) {
                    virt.setStrength(virtualizerStrength.toShort())
                }
            }
        } catch (_: Throwable) {
            // Ignore unsupported Virtualizer HAL errors.
        }
    }

    private fun releaseEffects() {
        boundSessionId = 0
        try {
            dynamicsProcessing?.enabled = false
            dynamicsProcessing?.release()
        } catch (_: Throwable) {
        } finally {
            dynamicsProcessing = null
        }

        try {
            bassBoost?.enabled = false
            bassBoost?.release()
        } catch (_: Throwable) {
        } finally {
            bassBoost = null
        }

        try {
            virtualizer?.enabled = false
            virtualizer?.release()
        } catch (_: Throwable) {
        } finally {
            virtualizer = null
        }
    }
}
