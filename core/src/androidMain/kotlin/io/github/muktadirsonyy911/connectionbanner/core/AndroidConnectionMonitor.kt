package io.github.muktadirsonyy911.connectionbanner.core

import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import java.io.EOFException
import java.io.IOException
import java.net.HttpURLConnection
import java.net.SocketException
import java.net.SocketTimeoutException
import java.net.URL
import java.security.cert.CertificateExpiredException
import java.security.cert.CertificateNotYetValidException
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

    /** Android looks for sign-in pages itself: no request of our own over plain http. */
    override fun findSignInPage(
        urls: List<String>,
        timeoutMs: Long,
        callback: (found: Boolean) -> Unit,
    ) = callback(
        try {
            connectivity.getNetworkCapabilities(connectivity.activeNetwork)
                ?.hasCapability(NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL) == true
        } catch (_: RuntimeException) {
            false
        },
    )

    override fun startNetworkUpdates(onChange: (NetworkType) -> Unit) {
        val callback = object : ConnectivityManager.NetworkCallback() {
            private var type = NetworkType.NONE
            private var blocked = false
            private var reported: NetworkType? = null

            override fun onAvailable(network: Network) {
                type = try {
                    typeOf(connectivity.getNetworkCapabilities(network))
                } catch (_: RuntimeException) {
                    NetworkType.OTHER
                }
                blocked = false
                report() // Also from one Wi-Fi to another.
            }

            // Comes often, also for a change of signal: pass on only a new kind of network.
            override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) {
                type = typeOf(capabilities)
                if (current() != reported) report()
            }

            // Android 10 and later: mobile data turned off for this app, or a power saver.
            override fun onBlockedStatusChanged(network: Network, blocked: Boolean) {
                this.blocked = blocked
                if (current() != reported) report()
            }

            override fun onLost(network: Network) {
                type = NetworkType.NONE
                blocked = false
                report()
            }

            private fun current() = if (blocked) NetworkType.APP_BLOCKED else type

            private fun report() {
                val now = current()
                reported = now
                main.post { onChange(now) }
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

    override fun openSettings(type: BannerType) {
        val page = when (type) {
            // The page of a Wi-Fi network has its sign-in too.
            BannerType.WIFI_NO_INTERNET, BannerType.CAPTIVE_PORTAL ->
                Intent(Settings.ACTION_WIFI_SETTINGS)
            BannerType.VPN_NO_INTERNET -> Intent(Settings.ACTION_VPN_SETTINGS)
            BannerType.WRONG_CLOCK -> Intent(Settings.ACTION_DATE_SETTINGS)
            BannerType.APP_BLOCKED -> Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", app.packageName, null),
            )
            else -> Intent(Settings.ACTION_WIRELESS_SETTINGS)
        }
        for (intent in listOf(page, Intent(Settings.ACTION_SETTINGS))) {
            try {
                app.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return
            } catch (_: RuntimeException) {
                // Some phones lack a page, or keep it closed to apps.
            }
        }
    }

    override fun stop() {
        networkCallback?.let(connectivity::unregisterNetworkCallback)
        networkCallback = null
        activityCallbacks?.let(app::unregisterActivityLifecycleCallbacks)
        activityCallbacks = null
        io.shutdown()
    }
}

internal actual val settingsBanners: Set<BannerType> = setOf(
    BannerType.OFFLINE,
    BannerType.WIFI_NO_INTERNET,
    BannerType.VPN_NO_INTERNET,
    BannerType.APP_BLOCKED,
    BannerType.WRONG_CLOCK,
    BannerType.CAPTIVE_PORTAL,
)

/** A VPN also names the network under it. */
private fun typeOf(capabilities: NetworkCapabilities?): NetworkType = when {
    capabilities == null -> NetworkType.OTHER
    capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN) -> NetworkType.VPN
    capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> NetworkType.WIFI
    capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> NetworkType.MOBILE
    else -> NetworkType.OTHER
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
        when {
            e.causes().any { it is CertificateExpiredException || it is CertificateNotYetValidException } ->
                ProbeAnswer.WrongDate
            // A connection that dropped during the handshake is no sign-in page.
            e.causes().any {
                it is SocketException || it is EOFException || it is SocketTimeoutException
            } -> ProbeAnswer.None
            else -> ProbeAnswer.InterceptedTls
        }
    } catch (_: IOException) {
        ProbeAnswer.None
    } catch (_: RuntimeException) {
        ProbeAnswer.None // A bad address, or no INTERNET permission.
    } finally {
        connection?.disconnect()
    }
}

private fun Throwable.causes(): Sequence<Throwable> = generateSequence(this) { it.cause }.take(8)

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
