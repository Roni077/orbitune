package com.orbitune.music

import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Log
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

/**
 * Exports redacted plain-text debug logs into `Download/Orbitune/` via
 * [MediaStore.Downloads] on Android 10+ (zero extra permissions), falling back
 * cleanly to app-specific external Downloads storage on Android 7-9 when public
 * storage is not writable without runtime permission.
 */
class DebugLogExportChannel(
    private val context: Context,
) : MethodChannel.MethodCallHandler {

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "saveToDownloads" -> handleSaveToDownloads(call, result)
            else -> result.notImplemented()
        }
    }

    fun dispose() {
        executor.shutdown()
    }

    private fun handleSaveToDownloads(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val rawName = call.argument<String>("fileName")
        val content = call.argument<String>("content")
        if (content == null) {
            result.error("INVALID_ARGS", "Missing debug log content.", null)
            return
        }
        val safeName = sanitizeFileName(rawName)
        val bytes = content.toByteArray(Charsets.UTF_8)

        executor.execute {
            try {
                val payload = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    writeViaMediaStore(safeName, bytes)
                } else {
                    writeLegacyDownloads(safeName, bytes)
                }
                Log.d(TAG, "Saved debug log: ${payload["displayPath"]} (${bytes.size} bytes)")
                mainHandler.post { result.success(payload) }
            } catch (error: Throwable) {
                Log.w(TAG, "Failed to export debug log $safeName: ${error.message}", error)
                mainHandler.post {
                    result.error(
                        "LOG_EXPORT_ERROR",
                        error.message ?: "Failed to save debug log to Downloads.",
                        null,
                    )
                }
            }
        }
    }

    private fun writeViaMediaStore(
        safeName: String,
        bytes: ByteArray,
    ): Map<String, Any?> {
        val resolver = context.contentResolver
        val relativePath = "${Environment.DIRECTORY_DOWNLOADS}/$SUBDIR"
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, safeName)
            put(MediaStore.Downloads.MIME_TYPE, "text/plain")
            put(MediaStore.Downloads.RELATIVE_PATH, relativePath)
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: throw IOException("MediaStore returned null URI for $safeName.")

        try {
            resolver.openOutputStream(uri, "w")?.use { output ->
                output.write(bytes)
                output.flush()
            } ?: throw IOException("Unable to open output stream for $uri.")

            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
        } catch (error: Throwable) {
            runCatching { resolver.delete(uri, null, null) }
            throw error
        }

        return mapOf(
            "uri" to uri.toString(),
            "displayPath" to "$relativePath/$safeName",
            "bytesWritten" to bytes.size,
        )
    }

    @Suppress("DEPRECATION")
    private fun writeLegacyDownloads(
        safeName: String,
        bytes: ByteArray,
    ): Map<String, Any?> {
        val publicDir = File(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
            SUBDIR,
        )
        val targetFile = try {
            if (!publicDir.exists()) {
                publicDir.mkdirs()
            }
            val candidate = File(publicDir, safeName)
            candidate.writeBytes(bytes)
            candidate
        } catch (error: Throwable) {
            Log.w(
                TAG,
                "Public Downloads unavailable on API ${Build.VERSION.SDK_INT}; " +
                    "falling back to app-specific Downloads: ${error.message}",
            )
            val appDownloadsBase = context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
                ?: context.filesDir
            val fallbackDir = File(appDownloadsBase, SUBDIR)
            if (!fallbackDir.exists()) {
                fallbackDir.mkdirs()
            }
            val fallbackFile = File(fallbackDir, safeName)
            fallbackFile.writeBytes(bytes)
            fallbackFile
        }

        return mapOf(
            "uri" to Uri.fromFile(targetFile).toString(),
            "displayPath" to targetFile.absolutePath,
            "bytesWritten" to bytes.size,
        )
    }

    private fun sanitizeFileName(rawName: String?): String {
        val stripped = rawName
            ?.trim()
            ?.replace('\\', '/')
            ?.substringAfterLast('/')
            ?.replace("..", "")
            ?.replace(Regex("[^A-Za-z0-9._-]"), "_")
            .orEmpty()
        val base = stripped.ifEmpty { "orbitune_debug_${System.currentTimeMillis()}.log" }
        return if (base.endsWith(".log", ignoreCase = true) ||
            base.endsWith(".txt", ignoreCase = true)
        ) {
            base
        } else {
            "$base.log"
        }
    }

    companion object {
        private const val TAG = "Orbitune.DebugLog"
        private const val SUBDIR = "Orbitune"
    }
}
