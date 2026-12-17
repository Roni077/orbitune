package com.orbitune.music

import android.Manifest
import android.content.ContentUris
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Queries Android [MediaStore.Audio.Media] under Scoped Storage on a
 * background executor thread and returns normalized audio file metadata maps.
 */
class LocalMediaStoreChannel(
    private val context: Context,
) : MethodChannel.MethodCallHandler {

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "scanAudioFiles" -> handleScanAudioFiles(result)
            else -> result.notImplemented()
        }
    }

    private fun handleScanAudioFiles(result: MethodChannel.Result) {
        val permission = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_AUDIO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }
        val granted = ContextCompat.checkSelfPermission(
            context,
            permission,
        ) == PackageManager.PERMISSION_GRANTED

        if (!granted) {
            result.error(
                "PERMISSION_DENIED",
                "Audio storage permission is required to scan local music.",
                null,
            )
            return
        }

        executor.execute {
            try {
                val items = queryMediaStoreAudio()
                mainHandler.post { result.success(items) }
            } catch (error: Throwable) {
                mainHandler.post {
                    result.error(
                        "MEDIA_STORE_ERROR",
                        error.message ?: "Failed to query MediaStore audio.",
                        null,
                    )
                }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun queryMediaStoreAudio(): List<Map<String, Any?>> {
        val results = ArrayList<Map<String, Any?>>()
        val uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.MIME_TYPE,
            MediaStore.Audio.Media.DATA,
        )
        val selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0"
        val sortOrder = "${MediaStore.Audio.Media.TITLE} ASC"

        context.contentResolver.query(uri, projection, selection, null, sortOrder)?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumIdCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
            val dateAddedCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)
            val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.MIME_TYPE)
            val dataCol = cursor.getColumnIndex(MediaStore.Audio.Media.DATA)

            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val contentUri = ContentUris.withAppendedId(uri, id).toString()
                val rawPath = if (dataCol >= 0) cursor.getString(dataCol) else null

                results.add(
                    mapOf(
                        "id" to id.toString(),
                        "uri" to contentUri,
                        "filePath" to rawPath,
                        "title" to cursor.getString(titleCol),
                        "artist" to cursor.getString(artistCol),
                        "album" to cursor.getString(albumCol),
                        "albumId" to cursor.getLong(albumIdCol).toString(),
                        "durationMs" to cursor.getLong(durationCol),
                        "sizeBytes" to cursor.getLong(sizeCol),
                        "dateAddedMs" to (cursor.getLong(dateAddedCol) * 1000L),
                        "mimeType" to cursor.getString(mimeCol),
                    ),
                )
            }
        }
        return results
    }
}
