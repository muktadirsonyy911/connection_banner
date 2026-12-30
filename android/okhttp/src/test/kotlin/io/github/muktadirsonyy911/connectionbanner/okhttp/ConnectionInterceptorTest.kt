package io.github.muktadirsonyy911.connectionbanner.okhttp

import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import java.io.IOException

class ConnectionInterceptorTest {
    private val reports = mutableListOf<String>()
    private val client = OkHttpClient.Builder()
        .addInterceptor(ConnectionInterceptor(onFailure = { reports += "failure" }, onAnswer = { reports += "answer" }))
        .build()

    @Test
    fun anErrorPageIsAnAnswer() {
        MockWebServer().use { server ->
            server.enqueue(MockResponse().setResponseCode(500))
            val code = client.newCall(Request.Builder().url(server.url("/")).build()).execute().use { it.code }
            assertEquals(500, code)
        }
        assertEquals(listOf("answer"), reports)
    }

    @Test
    fun aGatewayWithoutItsServerIsAFailure() {
        MockWebServer().use { server ->
            server.enqueue(MockResponse().setResponseCode(503))
            client.newCall(Request.Builder().url(server.url("/")).build()).execute().close()
        }
        assertEquals(listOf("failure"), reports)
    }

    @Test
    fun noAnswerIsAFailure() {
        val url = MockWebServer().run { start(); url("/").also { shutdown() } }
        assertThrows(IOException::class.java) {
            client.newCall(Request.Builder().url(url).build()).execute()
        }
        assertEquals(listOf("failure"), reports)
    }

    @Test
    fun aCancelledCallSaysNothing() {
        MockWebServer().use { server ->
            val call = client.newCall(Request.Builder().url(server.url("/")).build())
            call.cancel()
            assertThrows(IOException::class.java) { call.execute() }
        }
        assertEquals(emptyList<String>(), reports)
    }
}
