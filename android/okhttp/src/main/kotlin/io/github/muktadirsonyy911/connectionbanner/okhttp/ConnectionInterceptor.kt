package io.github.muktadirsonyy911.connectionbanner.okhttp

import io.github.muktadirsonyy911.connectionbanner.core.ConnectionMonitor
import okhttp3.Interceptor
import okhttp3.Response
import java.io.IOException
import java.util.concurrent.TimeUnit

/**
 * Tells the monitor what each API call saw, so it reacts at once instead of at its next check.
 * Never changes the call.
 *
 * ```
 * OkHttpClient.Builder().addInterceptor(ConnectionInterceptor(ConnectionBanner.monitor))
 * ```
 *
 * Add it only to clients that call the app's own server: another site being down says nothing
 * about yours.
 */
public class ConnectionInterceptor internal constructor(
    private val onFailure: () -> Unit,
    private val onAnswer: (tookMs: Long) -> Unit,
) : Interceptor {
    public constructor(monitor: ConnectionMonitor) :
        this(monitor::reportNetworkFailure, monitor::reportServerAnswered)

    @Throws(IOException::class)
    override fun intercept(chain: Interceptor.Chain): Response {
        val startedAt = System.nanoTime()
        val response = try {
            chain.proceed(chain.request())
        } catch (e: IOException) {
            if (!chain.call().isCanceled()) onFailure()
            throw e
        }
        // A cached answer says nothing about the network.
        if (response.networkResponse == null) return response
        if (response.code in 502..504) {
            onFailure() // A gateway whose server is down.
        } else {
            onAnswer(TimeUnit.NANOSECONDS.toMillis(System.nanoTime() - startedAt))
        }
        return response
    }
}
