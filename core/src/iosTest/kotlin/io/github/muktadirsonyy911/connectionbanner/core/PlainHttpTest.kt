@file:OptIn(ExperimentalForeignApi::class, ObsoleteWorkersApi::class)

package io.github.muktadirsonyy911.connectionbanner.core

import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.addressOf
import kotlinx.cinterop.alloc
import kotlinx.cinterop.convert
import kotlinx.cinterop.memScoped
import kotlinx.cinterop.ptr
import kotlinx.cinterop.reinterpret
import kotlinx.cinterop.sizeOf
import kotlinx.cinterop.usePinned
import kotlinx.cinterop.value
import platform.Foundation.NSDate
import platform.Foundation.NSRunLoop
import platform.Foundation.dateWithTimeIntervalSinceNow
import platform.Foundation.runUntilDate
import platform.posix.AF_INET
import platform.posix.SOCK_STREAM
import platform.posix.accept
import platform.posix.bind
import platform.posix.close
import platform.posix.getsockname
import platform.posix.listen
import platform.posix.recv
import platform.posix.send
import platform.posix.sockaddr_in
import platform.posix.socket
import platform.posix.socklen_tVar
import kotlin.native.concurrent.ObsoleteWorkersApi
import kotlin.native.concurrent.TransferMode
import kotlin.native.concurrent.Worker
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** The real requests over plain http, against a small server in the test itself. */
class PlainHttpTest {
    @Test
    fun aRedirectOrAPageIsASignInPage() {
        assertEquals(true, look("HTTP/1.1 302 Found\r\nLocation: http://login.hotspot/\r\n\r\n"))
        assertEquals(true, look("HTTP/1.0 200 OK\r\nContent-Type: text/html\r\n\r\n"))
        assertEquals(true, look("HTTP/1.1 511 Network Authentication Required\r\n\r\n"))
    }

    @Test
    fun otherAnswersAreNoSignInPage() {
        assertEquals(false, look("HTTP/1.1 204 No Content\r\n\r\n"))
        assertEquals(false, look("HTTP/1.1 503 Service Unavailable\r\n\r\n"))
        assertEquals(false, look("SSH-2.0-OpenSSH_9.9\r\n"))
        assertEquals(false, look("")) // Hangs up at once.
    }

    @Test
    fun nobodyAnswers() {
        assertEquals(false, wait { findSignInPageOverHttp(listOf("https://127.0.0.1:9/a"), 1_000, it) })
        assertEquals(false, wait { findSignInPageOverHttp(emptyList(), 1_000, it) })
        assertEquals(false, wait { findSignInPageOverHttp(listOf("not an address"), 1_000, it) })
    }

    @Test
    fun theRequest() {
        var request = ""
        look("HTTP/1.1 204 No Content\r\n\r\n") { request = it }
        assertTrue(
            Regex("HEAD /generate_204 HTTP/1\\.1\r\nHost: 127\\.0\\.0\\.1:\\d+\r\nConnection: close\r\n\r\n")
                .matches(request),
            request,
        )
    }

    @Test
    fun statusLines() {
        assertEquals(302, statusOf("HTTP/1.1 302"))
        assertEquals(204, statusOf("HTTP/1.0 204"))
        assertNull(statusOf("HTTP/1.1 ab"))
        assertNull(statusOf(""))
    }

    private fun look(answer: String, onRequest: (String) -> Unit = {}): Boolean? {
        val listener = socket(AF_INET, SOCK_STREAM, 0)
        val port = memScoped {
            val address = alloc<sockaddr_in>()
            address.sin_len = sizeOf<sockaddr_in>().convert()
            address.sin_family = AF_INET.convert()
            address.sin_port = 0u
            address.sin_addr.s_addr = 0x0100007Fu // 127.0.0.1
            assertEquals(0, bind(listener, address.ptr.reinterpret(), sizeOf<sockaddr_in>().convert()))
            assertEquals(0, listen(listener, 4))
            val size = alloc<socklen_tVar>().apply { value = sizeOf<sockaddr_in>().convert() }
            getsockname(listener, address.ptr.reinterpret(), size.ptr)
            val raw = address.sin_port.toInt()
            (raw and 0xFF shl 8) or (raw shr 8)
        }
        val worker = Worker.start()
        val served = worker.execute(TransferMode.SAFE, { listener to answer }) { (listener, answer) ->
            val client = accept(listener, null, null)
            val buffer = ByteArray(1024)
            val read = buffer.usePinned { recv(client, it.addressOf(0), 1024u, 0) }.toInt()
            val bytes = answer.encodeToByteArray()
            if (bytes.isNotEmpty()) bytes.usePinned { send(client, it.addressOf(0), bytes.size.convert(), 0) }
            close(client)
            buffer.decodeToString(0, maxOf(read, 0))
        }
        val found = wait {
            findSignInPageOverHttp(listOf("https://127.0.0.1:$port/generate_204"), 5_000, it)
        }
        onRequest(served.result)
        close(listener)
        worker.requestTermination()
        return found
    }

    /** The answers come on the main thread, which this is. */
    private fun wait(ask: ((Boolean) -> Unit) -> Unit): Boolean? {
        var found: Boolean? = null
        ask { found = it }
        repeat(600) {
            if (found == null) {
                NSRunLoop.mainRunLoop.runUntilDate(NSDate.dateWithTimeIntervalSinceNow(0.01))
            }
        }
        return found
    }
}
