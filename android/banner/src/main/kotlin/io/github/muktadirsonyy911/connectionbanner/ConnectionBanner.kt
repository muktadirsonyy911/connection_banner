package io.github.muktadirsonyy911.connectionbanner

import android.app.Activity
import android.app.Application
import android.os.Bundle
import android.view.Gravity
import android.view.ViewGroup
import android.widget.FrameLayout
import io.github.muktadirsonyy911.connectionbanner.core.AndroidConnectionMonitor
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionConfig
import io.github.muktadirsonyy911.connectionbanner.core.ConnectionMonitor
import java.util.Collections
import java.util.WeakHashMap

/**
 * The connection banner on top of every activity. In `Application.onCreate`:
 *
 * ```
 * ConnectionBanner.install(this, "https://api.example.com")
 * ```
 */
public object ConnectionBanner {
    private var installed: ConnectionMonitor? = null
    private val skipped: MutableSet<Activity> = Collections.newSetFromMap(WeakHashMap())

    /** The app's monitor. Call [install] or [startMonitor] first. */
    @JvmStatic
    public val monitor: ConnectionMonitor
        get() = checkNotNull(installed) { "Call ConnectionBanner.install() in Application.onCreate()" }

    @JvmStatic
    public fun install(application: Application, serverUrl: String?): ConnectionMonitor =
        install(application, ConnectionConfig(serverUrl), BannerStyle())

    /** Starts the monitor and shows the banner in every activity. Later calls change nothing. */
    @JvmStatic
    @JvmOverloads
    public fun install(
        application: Application,
        config: ConnectionConfig,
        style: BannerStyle = BannerStyle(),
    ): ConnectionMonitor {
        installed?.let { return it }
        val monitor = startMonitor(application, config)
        application.registerActivityLifecycleCallbacks(BannerAttacher(monitor, style))
        return monitor
    }

    /** Starts the monitor only, for apps that show the state themselves (or with Compose). */
    @JvmStatic
    public fun startMonitor(application: Application, config: ConnectionConfig): ConnectionMonitor {
        installed?.let { return it }
        return AndroidConnectionMonitor.create(application, config).also {
            installed = it
            it.start()
        }
    }

    /** Keeps the banner off [activity]. Call it in `onCreate`. */
    @JvmStatic
    public fun skip(activity: Activity) {
        skipped.add(activity)
    }

    internal fun isSkipped(activity: Activity) = activity in skipped
}

private class BannerAttacher(
    private val monitor: ConnectionMonitor,
    private val style: BannerStyle,
) : Application.ActivityLifecycleCallbacks {
    override fun onActivityStarted(activity: Activity) {
        if (ConnectionBanner.isSkipped(activity)) return
        val decor = activity.window?.decorView as? ViewGroup ?: return
        if (decor.findViewById<ConnectionBannerView>(R.id.connection_banner_view) != null) return
        val banner = ConnectionBannerView(activity)
        banner.id = R.id.connection_banner_view
        banner.style = style
        banner.monitor = monitor
        decor.addView(
            banner,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
                if (style.position == BannerPosition.BOTTOM) Gravity.BOTTOM else Gravity.TOP,
            ),
        )
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit
    override fun onActivityResumed(activity: Activity) = Unit
    override fun onActivityPaused(activity: Activity) = Unit
    override fun onActivityStopped(activity: Activity) = Unit
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit
    override fun onActivityDestroyed(activity: Activity) = Unit
}
