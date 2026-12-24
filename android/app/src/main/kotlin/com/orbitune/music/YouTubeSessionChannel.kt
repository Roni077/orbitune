package com.orbitune.music

import android.annotation.SuppressLint
import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayInputStream
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference

/**
 * Headless Android [WebView] bridge capturing live BotGuard/EJS-solved
 * YouTube audio stream URLs (`&pot=`, solved `n`/`sig`) and session
 * `visitorData` without external binaries or third-party proxy servers.
 */
class YouTubeSessionChannel(
    private val context: Context,
) : MethodChannel.MethodCallHandler {

    private enum class WebViewPurpose {
        RESOLVE_EMBED,
        SESSION_CONTEXT,
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    private var activeWebView: WebView? = null

    @Volatile
    private var activeWebViewPurpose: WebViewPurpose? = null

    @Volatile
    private var activeCancel: (() -> Unit)? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "resolveEmbedStream" -> {
                val videoId = call.argument<String>("videoId")?.trim().orEmpty()
                if (videoId.isEmpty()) {
                    result.error("INVALID_ARGS", "Missing videoId.", null)
                    return
                }
                mainHandler.post { resolveViaEmbedWebView(videoId, result) }
            }
            "getSessionContext" -> {
                mainHandler.post { fetchSessionContext(result) }
            }
            else -> result.notImplemented()
        }
    }

    fun dispose() {
        mainHandler.post {
            val cancel = activeCancel
            activeCancel = null
            cancel?.invoke()
            destroyActiveWebView()
        }
    }

    private fun logDebug(message: String) {
        val safeMessage = NativeLogBuffer.sanitizeMessageUrls(message)
        Log.d(TAG, safeMessage)
        NativeLogBuffer.record(LOG_BUFFER_TAG, "DEBUG", safeMessage)
    }

    private fun logWarn(message: String, error: Throwable? = null) {
        val safeMessage = NativeLogBuffer.sanitizeMessageUrls(message)
        if (error != null) {
            Log.w(TAG, safeMessage, error)
        } else {
            Log.w(TAG, safeMessage)
        }
        NativeLogBuffer.record(LOG_BUFFER_TAG, "WARNING", safeMessage)
    }

    private fun destroyActiveWebView(expected: WebView? = null) {
        val current = activeWebView
        if (expected != null && current !== expected) {
            return
        }
        current?.let { webView ->
            runCatching {
                webView.stopLoading()
                webView.loadUrl("about:blank")
                webView.clearHistory()
                webView.destroy()
            }
        }
        activeWebView = null
        activeWebViewPurpose = null
        activeCancel = null
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun resolveViaEmbedWebView(
        videoId: String,
        result: MethodChannel.Result,
    ) {
        val previousCancel = activeCancel
        activeCancel = null
        previousCancel?.invoke()
        destroyActiveWebView()

        val completed = AtomicBoolean(false)
        logDebug("resolveEmbedStream start videoId=$videoId")

        val webView = try {
            WebView(context.applicationContext)
        } catch (error: Throwable) {
            logWarn("resolveEmbedStream WebView unavailable for $videoId: ${error.message}", error)
            result.error("WEBVIEW_UNAVAILABLE", error.message, null)
            return
        }
        activeWebView = webView
        activeWebViewPurpose = WebViewPurpose.RESOLVE_EMBED

        val settings: WebSettings = webView.settings
        settings.javaScriptEnabled = true
        settings.domStorageEnabled = true
        settings.mediaPlaybackRequiresUserGesture = false
        settings.loadsImagesAutomatically = false
        settings.blockNetworkImage = true
        settings.cacheMode = WebSettings.LOAD_DEFAULT
        val defaultUa = settings.userAgentString

        val timeoutRunnableRef = AtomicReference<Runnable?>(null)

        fun finishSuccess(payload: Map<String, Any?>) {
            if (!completed.compareAndSet(false, true)) return
            mainHandler.post {
                timeoutRunnableRef.get()?.let { mainHandler.removeCallbacks(it) }
                destroyActiveWebView(expected = webView)
                result.success(payload)
            }
        }

        fun finishNull() {
            if (!completed.compareAndSet(false, true)) return
            mainHandler.post {
                timeoutRunnableRef.get()?.let { mainHandler.removeCallbacks(it) }
                destroyActiveWebView(expected = webView)
                result.success(null)
            }
        }

        activeCancel = {
            if (completed.compareAndSet(false, true)) {
                timeoutRunnableRef.get()?.let { mainHandler.removeCallbacks(it) }
                logDebug("resolveEmbedStream cancelled for videoId=$videoId (superseded or disposed)")
                result.success(null)
            }
        }

        val capturedPoToken = AtomicReference<String?>(null)
        val capturedUserAgent = AtomicReference(defaultUa)

        val timeoutRunnable = Runnable {
            logWarn(
                "resolveEmbedStream timed out after 12000ms for videoId=$videoId " +
                    "(hasPot=${!capturedPoToken.get().isNullOrBlank()})",
            )
            finishNull()
        }
        timeoutRunnableRef.set(timeoutRunnable)
        mainHandler.postDelayed(timeoutRunnable, 12_000L)

        webView.webViewClient = object : WebViewClient() {
            override fun shouldInterceptRequest(
                view: WebView?,
                request: WebResourceRequest?,
            ): WebResourceResponse? {
                val uri = request?.url ?: return null
                val host = uri.host?.lowercase().orEmpty()
                val path = uri.path.orEmpty()

                if (host.endsWith("googlevideo.com") && path.contains("/videoplayback")) {
                    val mime = uri.getQueryParameter("mime")?.lowercase().orEmpty()
                    val pot = uri.getQueryParameter("pot")?.takeIf { it.isNotBlank() }
                    if (pot != null) {
                        capturedPoToken.set(pot)
                    }
                    val reqUa = request.requestHeaders["User-Agent"]
                        ?: request.requestHeaders["user-agent"]
                    if (!reqUa.isNullOrBlank()) {
                        capturedUserAgent.set(reqUa)
                    }
                    val umpParam = uri.getQueryParameter("ump")
                    val hasUmp = umpParam != null && umpParam != "0"
                    val sabrParam = uri.getQueryParameter("sabr")
                    val hasSabr = sabrParam != null && sabrParam != "0"
                    val clen = uri.getQueryParameter("clen")?.toLongOrNull()
                    logDebug(
                        "Intercepted videoplayback videoId=$videoId mime=$mime " +
                            "hasPot=${pot != null} hasUmp=$hasUmp sabr=$hasSabr " +
                            "clen=${clen ?: -1} url=${sanitizeUrlForLog(uri)}",
                    )

                    if (!mime.startsWith("audio/")) {
                        logDebug(
                            "Skipping intercepted videoplayback videoId=$videoId: " +
                                "non-audio mime=${mime.ifEmpty { "<missing>" }}",
                        )
                        return super.shouldInterceptRequest(view, request)
                    }

                    if (hasUmp || hasSabr) {
                        logWarn(
                            "Skipping intercepted videoplayback videoId=$videoId: " +
                                "hasUmp=$hasUmp hasSabr=$hasSabr mime=$mime clen=${clen ?: -1}",
                        )
                        return super.shouldInterceptRequest(view, request)
                    }

                    mainHandler.removeCallbacks(timeoutRunnable)
                    val cleanUri = stripRangeParam(uri)
                    val poToken = capturedPoToken.get()
                    val userAgent = capturedUserAgent.get()
                    logDebug(
                        "Matched audio URL videoId=$videoId mime=$mime " +
                            "hasPot=${!poToken.isNullOrBlank()} " +
                            "clen=${clen ?: -1} url=${sanitizeUrlForLog(cleanUri)}",
                    )
                    finishSuccess(
                        mapOf(
                            "uri" to cleanUri.toString(),
                            "mimeType" to mime,
                            "poToken" to poToken,
                            "userAgent" to userAgent,
                            "contentLength" to clen,
                        ),
                    )
                    // Return an empty 204 so WebView does not buffer audio data.
                    return WebResourceResponse(
                        "text/plain",
                        "utf-8",
                        204,
                        "No Content",
                        emptyMap(),
                        ByteArrayInputStream(ByteArray(0)),
                    )
                }
                return super.shouldInterceptRequest(view, request)
            }

            override fun onPageFinished(view: WebView?, url: String?) {
                super.onPageFinished(view, url)
                if (completed.get()) return
                view?.evaluateJavascript(
                    """
                    (function() {
                      try {
                        var v = document.querySelector('video');
                        if (v) { v.muted = true; v.volume = 0; v.play().catch(function(){}); }
                        var btn = document.querySelector('.ytp-large-play-button');
                        if (btn) { btn.click(); }
                      } catch (_) {}
                    })();
                    """.trimIndent(),
                    null,
                )
            }
        }

        val embedUrl = "https://www.youtube.com/embed/$videoId?autoplay=1&mute=1&playsinline=1"
        webView.loadUrl(
            embedUrl,
            mapOf("Referer" to "https://www.youtube.com/"),
        )
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun fetchSessionContext(result: MethodChannel.Result) {
        if (activeWebView != null && activeWebViewPurpose == WebViewPurpose.RESOLVE_EMBED) {
            logWarn("getSessionContext skipped: resolveEmbedStream is in flight.")
            result.success(null)
            return
        }

        val previousCancel = activeCancel
        activeCancel = null
        previousCancel?.invoke()
        destroyActiveWebView()

        val completed = AtomicBoolean(false)
        logDebug("getSessionContext start")

        val webView = try {
            WebView(context.applicationContext)
        } catch (error: Throwable) {
            logWarn("getSessionContext WebView unavailable: ${error.message}", error)
            result.error("WEBVIEW_UNAVAILABLE", error.message, null)
            return
        }
        activeWebView = webView
        activeWebViewPurpose = WebViewPurpose.SESSION_CONTEXT

        val settings: WebSettings = webView.settings
        settings.javaScriptEnabled = true
        settings.domStorageEnabled = true
        settings.loadsImagesAutomatically = false
        settings.blockNetworkImage = true
        val ua = settings.userAgentString

        val timeoutRunnableRef = AtomicReference<Runnable?>(null)

        activeCancel = {
            if (completed.compareAndSet(false, true)) {
                timeoutRunnableRef.get()?.let { mainHandler.removeCallbacks(it) }
                logDebug("getSessionContext cancelled (superseded or disposed)")
                result.success(null)
            }
        }

        val timeoutRunnable = Runnable {
            if (completed.compareAndSet(false, true)) {
                logWarn("getSessionContext timed out after 8000ms (uaLen=${ua.length})")
                destroyActiveWebView(expected = webView)
                result.success(mapOf("userAgent" to ua))
            }
        }
        timeoutRunnableRef.set(timeoutRunnable)
        mainHandler.postDelayed(timeoutRunnable, 8_000L)

        webView.webViewClient = object : WebViewClient() {
            override fun onPageFinished(view: WebView?, url: String?) {
                super.onPageFinished(view, url)
                if (completed.get()) return
                view?.evaluateJavascript(
                    "(function(){ try { return (window.ytcfg && window.ytcfg.get) ? (window.ytcfg.get('VISITOR_DATA') || '') : ''; } catch(_) { return ''; } })();",
                ) { raw ->
                    if (completed.compareAndSet(false, true)) {
                        mainHandler.removeCallbacks(timeoutRunnable)
                        val cleaned = raw?.trim()?.trim('"')?.takeIf {
                            it.isNotEmpty() && it != "null"
                        }
                        logDebug(
                            "getSessionContext completed hasVisitorData=${cleaned != null} uaLen=${ua.length}",
                        )
                        destroyActiveWebView(expected = webView)
                        result.success(
                            mapOf(
                                "visitorData" to cleaned,
                                "userAgent" to ua,
                            ),
                        )
                    }
                }
            }
        }

        webView.loadUrl(
            "https://www.youtube.com/embed/M7lc1UVf-VE?autoplay=0&mute=1",
            mapOf("Referer" to "https://www.youtube.com/"),
        )
    }

    private fun stripRangeParam(uri: Uri): Uri {
        if (!uri.queryParameterNames.contains("range")) {
            return uri
        }
        val builder = uri.buildUpon().clearQuery()
        for (name in uri.queryParameterNames) {
            if (name == "range") continue
            for (value in uri.getQueryParameters(name)) {
                builder.appendQueryParameter(name, value)
            }
        }
        return builder.build()
    }

    private fun sanitizeUrlForLog(uri: Uri): String {
        val names = uri.queryParameterNames
        if (names.isEmpty()) {
            return uri.toString()
        }
        val builder = uri.buildUpon().clearQuery()
        for (name in names) {
            if (REDACTED_QUERY_KEYS.contains(name.lowercase())) continue
            for (value in uri.getQueryParameters(name)) {
                builder.appendQueryParameter(name, value)
            }
        }
        return builder.build().toString()
    }

    companion object {
        private const val TAG = "Orbitune.YtSession"
        private const val LOG_BUFFER_TAG = "YtSession"
        private val REDACTED_QUERY_KEYS = setOf(
            "sig",
            "signature",
            "s",
            "lsig",
            "pot",
            "n",
            "ip",
        )
    }
}
