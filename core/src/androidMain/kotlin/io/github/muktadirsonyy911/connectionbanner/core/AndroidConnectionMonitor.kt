package io.github.muktadirsonyy911.connectionbanner.core

import android.app.Activity
import android.app.Application
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import java.io.IOException
import java.net.HttpURLConnection
import java.net.SocketException
import java.net.URL
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException
import javax.net.ssl.SSLException

public object AndroidConnectionMonitor {
    /** A monitor for the whole app. Call [ConnectionMonitor.start] on it to begin. */
    @JvmStatic
    public fun create(context: Context, config: ConnectionConfig): ConnectionMonitor =
        ConnectionMonitor(config, AndroidPlatform(context.applicationContext as Application))
}

internal class AndroidPlatform(private val app: Application) : Platform {
    private val main = Handler(Looper.getMainLooper())
    private val connectivity =
        app.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    private val io: ExecutorService = Executors.newCachedThreadPool { task ->
        Thread(task, "connection-banner").apply { isDaemon = true }
    }

    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var activityCallbacks: ForegroundWatcher? = null

    // Unlike uptimeMillis, this keeps counting while the phone sleeps.
    override fun nowMs(): Long = SystemClock.elapsedRealtime()

    override fun schedule(delayMs: Long, action: () -> Unit): () -> Unit {
        val runnable = Runnable(action)
        main.postDelayed(runnable, delayMs)
        return { main.removeCallbacks(runnable) }
    }

    override fun onMain(action: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) action() else main.post(action)
    }

    override fun head(url: String, timeoutMs: Long, callback: (ProbeAnswer) -> Unit) {
        try {
            io.execute {
                val answer = headBlocking(url, timeoutMs.toInt())
                main.post { callback(answer) }
            }
        } catch (_: RejectedExecutionException) {
            // Stopped.
        }
    }

    override fun startNetworkUpdates(onChange: (hasNetwork: Boolean) -> Unit) {
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                main.post { onChange(true) }
            }

            override fun onLost(network: Network) {
                main.post { onChange(false) }
            }
        }
        try {
            connectivity.registerDefaultNetworkCallback(callback)
            networkCallback = callback
        } catch (_: RuntimeException) {
            // Some phones refuse (too many callbacks): the timed checks still work.
        }
    }

    override fun startLifecycleUpdates(onChange: (foreground: Boolean) -> Unit) {
        activityCallbacks = ForegroundWatcher(onChange).also(app::registerActivityLifecycleCallbacks)
    }

    override fun stop() {
        networkCallback?.let(connectivity::unregisterNetworkCallback)
        networkCallback = null
        activityCallbacks?.let(app::unregisterActivityLifecycleCallbacks)
        activityCallbacks = null
        io.shutdown()
    }
}

internal fun headBlocking(url: String, timeoutMs: Int): ProbeAnswer {
    var connection: HttpURLConnection? = null
    return try {
        connection = URL(url).openConnection() as HttpURLConnection
        connection.requestMethod = "HEAD"
        connection.instanceFollowRedirects = false
        connection.useCaches = false
        connection.connectTimeout = timeoutMs
        connection.readTimeout = timeoutMs
        // A new connection each time: a pooled one can look alive after the network is gone.
        connection.setRequestProperty("Connection", "close")
        val code = connection.responseCode
        if (code > 0) ProbeAnswer.Status(code) else ProbeAnswer.None
    } catch (e: SSLException) {
        // A connection that dropped during the handshake is no sign-in page.
        if (e.droppedByNetwork()) ProbeAnswer.None else ProbeAnswer.InterceptedTls
    } catch (_: IOException) {
        ProbeAnswer.None
    } catch (_: RuntimeException) {
        ProbeAnswer.None // A bad address, or no INTERNET permission.
    } finally {
        connection?.disconnect()
    }
}

private fun Throwable.droppedByNetwork(): Boolean =
    generateSequence(this) { it.cause }.take(8).any {
        it is SocketException || it is java.io.EOFException || it is java.net.SocketTimeoutException
    }

/** In the foreground while any activity is started. */
internal class ForegroundWatcher(
    private val onChange: (foreground: Boolean) -> Unit,
) : Application.ActivityLifecycleCallbacks {
    // The activities themselves, not a count: the watcher may start after some activity did.
    private val started = mutableSetOf<Activity>()

    override fun onActivityStarted(activity: Activity) {
        started.add(activity)
        onChange(true)
    }

    override fun onActivityStopped(activity: Activity) {
        started.remove(activity)
        // A rotation stops and starts the activity: not a trip to the background.
        if (started.isEmpty() && !activity.isChangingConfigurations) onChange(false)
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit
    override fun onActivityResumed(activity: Activity) = Unit
    override fun onActivityPaused(activity: Activity) = Unit
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit
    override fun onActivityDestroyed(activity: Activity) = Unit
}
