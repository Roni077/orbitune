package com.orbitune.music

import android.net.Uri
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Thread-safe bounded ring buffer capturing native Kotlin diagnostic lines
 * with URL query-parameter redaction so they can be merged into exported logs.
 */
object NativeLogBuffer {
    private const val MAX_ENTRIES = 500
    private val REDACTED_QUERY_KEYS = setOf(
        "sig",
        "signature",
        "s",
        "lsig",
        "pot",
        "n",
        "ip",
        "key",
    )
    private val URL_PATTERN = Regex("""https?://[^\s<>"]+""")
    private val TRAILING_PUNCTUATION_PATTERN = Regex("""[.,;)\]]+$""")

    private val lock = Any()
    private val entries = ArrayDeque<String>()
    private val utcFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply {
        timeZone = TimeZone.getTimeZone("UTC")
    }

    /** Appends a UTC-timestamped, URL-redacted diagnostic entry. */
    fun record(tag: String, level: String, message: String) {
        val safeMessage = sanitizeMessageUrls(message)
        val normalizedLevel = level.trim().uppercase(Locale.US).ifEmpty { "INFO" }
        val normalizedTag = tag.trim().ifEmpty { "Native" }
        synchronized(lock) {
            val timestamp = utcFormat.format(Date())
            if (entries.size >= MAX_ENTRIES) {
                entries.removeFirst()
            }
            entries.addLast("[$timestamp][$normalizedLevel][$normalizedTag] $safeMessage")
        }
    }

    /** Atomically returns all buffered entries oldest-to-newest and clears the buffer. */
    fun drain(): List<String> {
        synchronized(lock) {
            if (entries.isEmpty()) {
                return emptyList()
            }
            val snapshot = ArrayList<String>(entries)
            entries.clear()
            return snapshot
        }
    }

    /** Redacts sensitive signed query parameters on every HTTP(S) URL inside [message]. */
    fun sanitizeMessageUrls(message: String): String {
        if (!message.contains("http://") && !message.contains("https://")) {
            return message
        }
        return URL_PATTERN.replace(message) { match ->
            val raw = match.value
            val suffix = TRAILING_PUNCTUATION_PATTERN.find(raw)?.value.orEmpty()
            val candidate = if (suffix.isEmpty()) raw else raw.substring(0, raw.length - suffix.length)
            "${sanitizeUrl(candidate)}$suffix"
        }
    }

    private fun sanitizeUrl(raw: String): String {
        val uri = runCatching { Uri.parse(raw) }.getOrNull() ?: return raw
        val scheme = uri.scheme?.lowercase(Locale.US)
        if (scheme != "http" && scheme != "https") return raw
        if (uri.host.isNullOrEmpty() || uri.encodedQuery.isNullOrEmpty()) return raw

        val builder = uri.buildUpon().clearQuery()
        var keptAny = false
        for (name in uri.queryParameterNames) {
            if (REDACTED_QUERY_KEYS.contains(name.lowercase(Locale.US))) {
                continue
            }
            val values = uri.getQueryParameters(name)
            for (value in values) {
                builder.appendQueryParameter(name, value)
                keptAny = true
            }
        }
        val built = builder.build().toString()
        return if (keptAny) built else built.removeSuffix("?")
    }
}
