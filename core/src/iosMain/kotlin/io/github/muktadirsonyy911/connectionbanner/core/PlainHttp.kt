@file:OptIn(ExperimentalForeignApi::class, BetaInteropApi::class)

package io.github.muktadirsonyy911.connectionbanner.core

import kotlinx.cinterop.BetaInteropApi
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.ObjCObjectVar
import kotlinx.cinterop.addressOf
import kotlinx.cinterop.alloc
import kotlinx.cinterop.convert
import kotlinx.cinterop.memScoped
import kotlinx.cinterop.ptr
import kotlinx.cinterop.reinterpret
import kotlinx.cinterop.usePinned
import kotlinx.cinterop.value
import platform.Foundation.NSInputStream
import platform.Foundation.NSOutputStream
import platform.Foundation.NSRunLoop
import platform.Foundation.NSRunLoopCommonModes
import platform.Foundation.NSStream
import platform.Foundation.NSStreamDelegateProtocol
import platform.Foundation.NSStreamEvent
import platform.Foundation.NSStreamEventEndEncountered
import platform.Foundation.NSStreamEventErrorOccurred
import platform.Foundation.NSStreamEventHasBytesAvailable
import platform.Foundation.NSStreamEventHasSpaceAvailable
import platform.Foundation.NSURL
import platform.Foundation.getStreamsToHostWithName
import platform.darwin.DISPATCH_TIME_NOW
import platform.darwin.NSEC_PER_MSEC
import platform.darwin.NSObject
import platform.darwin.dispatch_after
import platform.darwin.dispatch_get_main_queue
import platform.darwin.dispatch_time

/**
 * Asks [urls] over plain http. They answer 204 on a working network, so a page or a redirect is a
 * sign-in page. Any other error may come from a proxy or a router, and proves nothing.
 */
internal fun findSignInPageOverHttp(
    urls: List<String>,
    timeoutMs: Long,
    callback: (found: Boolean) -> Unit,
) {
    var left = urls.size
    var finished = false
    fun finish(found: Boolean) {
        if (finished) return
        finished = true
        callback(found)
    }
    if (urls.isEmpty()) return finish(false)
    for (url in urls) PlainHttpHead(url) { code ->
        left--
        when {
            code == 204 -> finish(false)
            code != null && (code in 200..399 || code == 511) -> finish(true)
            left == 0 -> finish(false)
        }
    }.start(timeoutMs)
}

/**
 * Gets the status [url] gives over plain http, or null. iOS keeps NSURLSession off plain http unless
 * the app's Info.plist allows it, so this speaks the few lines of HTTP itself.
 *
 * Not with the Network framework: its callbacks carry an object that crashes Kotlin.
 */
private class PlainHttpHead(
    url: String,
    private val callback: (Int?) -> Unit,
) : NSObject(), NSStreamDelegateProtocol {
    private val address = NSURL.URLWithString(url)
    private var input: NSInputStream? = null
    private var output: NSOutputStream? = null
    private var request: ByteArray? = null
    private var start = ""
    private var answered = false

    fun start(timeoutMs: Long) {
        val host = address?.host ?: return answer(null)
        val port = address.port?.intValue ?: 80
        val path = address.path?.ifEmpty { null } ?: "/"
        val name = if (port == 80) host else "$host:$port"
        request = "HEAD $path HTTP/1.1\r\nHost: $name\r\nConnection: close\r\n\r\n".encodeToByteArray()
        memScoped {
            val inputVar = alloc<ObjCObjectVar<NSInputStream?>>()
            val outputVar = alloc<ObjCObjectVar<NSOutputStream?>>()
            NSStream.getStreamsToHostWithName(host, port.convert(), inputVar.ptr, outputVar.ptr)
            input = inputVar.value
            output = outputVar.value
        }
        for (stream in listOfNotNull<NSStream>(input, output)) {
            stream.delegate = this
            stream.scheduleInRunLoop(NSRunLoop.mainRunLoop, NSRunLoopCommonModes)
            stream.open()
        }
        // It keeps this object alive too: a stream doesn't hold its delegate.
        dispatch_after(
            dispatch_time(DISPATCH_TIME_NOW, timeoutMs * NSEC_PER_MSEC.toLong()),
            dispatch_get_main_queue(),
        ) { answer(null) }
    }

    override fun stream(aStream: NSStream, handleEvent: NSStreamEvent) {
        when (handleEvent) {
            NSStreamEventHasSpaceAvailable -> request?.let { bytes ->
                request = null
                bytes.usePinned { output?.write(it.addressOf(0).reinterpret(), bytes.size.convert()) }
            }
            NSStreamEventHasBytesAvailable -> {
                val buffer = ByteArray(64)
                val read = buffer.usePinned {
                    input?.read(it.addressOf(0).reinterpret(), buffer.size.convert()) ?: 0
                }.toInt()
                if (read > 0) start += buffer.decodeToString(0, read)
                if (start.length >= STATUS_LENGTH) answer(statusOf(start))
            }
            NSStreamEventErrorOccurred, NSStreamEventEndEncountered -> answer(statusOf(start))
            else -> Unit
        }
    }

    private fun answer(code: Int?) {
        if (answered) return
        answered = true
        for (stream in listOfNotNull<NSStream>(input, output)) {
            stream.delegate = null
            stream.close()
        }
        callback(code)
    }
}

/** "HTTP/1.1 204" */
private const val STATUS_LENGTH = 12

/** The code in the first line of an HTTP answer, or null if it isn't one. */
internal fun statusOf(start: String): Int? =
    Regex("^HTTP/1\\.[01] (\\d{3})").find(start)?.groupValues?.get(1)?.toInt()
