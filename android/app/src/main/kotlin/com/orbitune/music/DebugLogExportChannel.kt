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
import java.util.concurrent.RejectedExecutionException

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

    @Volatile
    private var disposed = false

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "saveToDownloads" -> handleSaveToDownloads(call, result)
            "drainNativeLogs" -> result.success(NativeLogBuffer.drain())
            "deleteExportedLog" -> handleDeleteExportedLog(call, result)
            else -> result.notImplemented()
        }
    }

    fun dispose() {
        disposed = true
        executor.shutdown()
    }

    private fun handleSaveToDownloads(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        if (disposed || executor.isShutdown) {
            result.error(
                "CHANNEL_DISPOSED",
                "Debug log export channel is disposed.",
                null,
            )
            return
        }
        val rawName = call.argument<String>("fileName")
        val content = call.argument<String>("content")
        val existingUri = call.argument<String>("existingUri")?.trim()
        if (content == null) {
            result.error("INVALID_ARGS", "Missing debug log content.", null)
            return
        }
        val safeName = sanitizeFileName(rawName)
        val bytes = content.toByteArray(Charsets.UTF_8)

        try {
            executor.execute {
                try {
                    val payload = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        writeViaMediaStore(safeName, bytes, existingUri)
                    } else {
                        writeLegacyDownloads(safeName, bytes, existingUri)
                    }
                    val message = "Saved debug log: ${payload["displayPath"]} (${bytes.size} bytes, inPlace=${payload["updatedInPlace"] == true})"
                    Log.d(TAG, message)
                    NativeLogBuffer.record(TAG, "DEBUG", message)
                    mainHandler.post { result.success(payload) }
                } catch (error: Throwable) {
                    val message = "Failed to export debug log $safeName: ${error.message}"
                    Log.w(TAG, message, error)
                    NativeLogBuffer.record(TAG, "WARNING", message)
                    mainHandler.post {
                        result.error(
                            "LOG_EXPORT_ERROR",
                            error.message ?: "Failed to save debug log to Downloads.",
                            null,
                        )
                    }
                }
            }
        } catch (_: RejectedExecutionException) {
            result.error(
                "CHANNEL_DISPOSED",
                "Debug log export executor is shut down.",
                null,
            )
        }
    }

    private fun handleDeleteExportedLog(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        if (disposed || executor.isShutdown) {
            result.success(false)
            return
        }
        val rawUri = call.argument<String>("uri")?.trim().orEmpty()
        if (rawUri.isEmpty()) {
            result.success(false)
            return
        }

        try {
            executor.execute {
                val deleted = try {
                    val uri = Uri.parse(rawUri)
                    when (uri.scheme?.lowercase()) {
                        "content" -> context.contentResolver.delete(uri, null, null) > 0
                        "file" -> {
                            val path = uri.path
                            if (path.isNullOrEmpty()) {
                                false
                            } else {
                                val candidate = File(path)
                                if (isAllowedLegacyLogFile(candidate) && candidate.exists()) {
                                    candidate.delete()
                                } else {
                                    false
                                }
                            }
                        }
                        else -> false
                    }
                } catch (error: Throwable) {
                    val message = "Failed to delete exported log $rawUri: ${error.message}"
                    Log.w(TAG, message, error)
                    NativeLogBuffer.record(TAG, "WARNING", message)
                    false
                }
                mainHandler.post { result.success(deleted) }
            }
        } catch (_: RejectedExecutionException) {
            result.success(false)
        }
    }

    private fun writeViaMediaStore(
        safeName: String,
        bytes: ByteArray,
        existingUri: String?,
    ): Map<String, Any?> {
        val resolver = context.contentResolver
        val relativePath = "${Environment.DIRECTORY_DOWNLOADS}/$SUBDIR"

        if (!existingUri.isNullOrEmpty()) {
            val parsed = runCatching { Uri.parse(existingUri) }.getOrNull()
            if (parsed != null && parsed.scheme?.lowercase() == "content") {
                try {
                    val pendingValues = ContentValues().apply {
                        put(MediaStore.Downloads.IS_PENDING, 1)
                    }
                    val markedPending = runCatching {
                        resolver.update(parsed, pendingValues, null, null) > 0
                    }.getOrDefault(false)
                    try {
                        resolver.openOutputStream(parsed, "rwt")?.use { output ->
                            output.write(bytes)
                            output.flush()
                        } ?: throw IOException("Unable to open output stream for $parsed.")
                    } finally {
                        if (markedPending) {
                            runCatching {
                                pendingValues.clear()
                                pendingValues.put(MediaStore.Downloads.IS_PENDING, 0)
                                resolver.update(parsed, pendingValues, null, null)
                            }
                        }
                    }
                    return mapOf(
                        "uri" to parsed.toString(),
                        "displayPath" to "$relativePath/$safeName",
                        "bytesWritten" to bytes.size,
                        "updatedInPlace" to true,
                    )
                } catch (error: Throwable) {
                    val message = "In-place MediaStore update failed for $existingUri; creating fresh entry: ${error.message}"
                    Log.w(TAG, message)
                    NativeLogBuffer.record(TAG, "WARNING", message)
                }
            }
        }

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
            "updatedInPlace" to false,
        )
    }

    @Suppress("DEPRECATION")
    private fun writeLegacyDownloads(
        safeName: String,
        bytes: ByteArray,
        existingUri: String?,
    ): Map<String, Any?> {
        if (!existingUri.isNullOrEmpty()) {
            val parsed = runCatching { Uri.parse(existingUri) }.getOrNull()
            val path = parsed?.path
            if (parsed != null && parsed.scheme?.lowercase() == "file" && !path.isNullOrEmpty()) {
                val existingFile = File(path)
                if (isAllowedLegacyLogFile(existingFile)) {
                    try {
                        existingFile.parentFile?.let { parent ->
                            if (!parent.exists()) {
                                parent.mkdirs()
                            }
                        }
                        existingFile.writeBytes(bytes)
                        return mapOf(
                            "uri" to Uri.fromFile(existingFile).toString(),
                            "displayPath" to existingFile.absolutePath,
                            "bytesWritten" to bytes.size,
                            "updatedInPlace" to true,
                        )
                    } catch (error: Throwable) {
                        val message = "In-place legacy log update failed for $existingUri: ${error.message}"
                        Log.w(TAG, message)
                        NativeLogBuffer.record(TAG, "WARNING", message)
                    }
                }
            }
        }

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
            val message = "Public Downloads unavailable on API ${Build.VERSION.SDK_INT}; " +
                "falling back to app-specific Downloads: ${error.message}"
            Log.w(TAG, message)
            NativeLogBuffer.record(TAG, "WARNING", message)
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
            "updatedInPlace" to false,
        )
    }

    @Suppress("DEPRECATION")
    private fun isAllowedLegacyLogFile(file: File): Boolean {
        val candidateParent = runCatching { file.parentFile?.canonicalPath }.getOrNull() ?: return false
        val allowedDirs = listOfNotNull(
            File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
                SUBDIR,
            ),
            context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)?.let { File(it, SUBDIR) },
            File(context.filesDir, SUBDIR),
        ).mapNotNull { runCatching { it.canonicalPath }.getOrNull() }
        return allowedDirs.any { it == candidateParent }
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
