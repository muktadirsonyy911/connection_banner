@file:OptIn(ExperimentalForeignApi::class)

package io.github.muktadirsonyy911.connectionbanner.core

import kotlinx.cinterop.ExperimentalForeignApi
import platform.Foundation.NSError
import platform.Foundation.NSHTTPURLResponse
import platform.Foundation.NSMutableURLRequest
import platform.Foundation.NSNotificationCenter
import platform.Foundation.NSOperationQueue
import platform.Foundation.NSThread
import platform.Foundation.NSURL
import platform.Foundation.NSURLErrorClientCertificateRejected
import platform.Foundation.NSURLErrorClientCertificateRequired
import platform.Foundation.NSURLErrorDomain
import platform.Foundation.NSURLErrorServerCertificateHasBadDate
import platform.Foundation.NSURLErrorServerCertificateHasUnknownRoot
import platform.Foundation.NSURLErrorServerCertificateNotYetValid
import platform.Foundation.NSURLErrorServerCertificateUntrusted
import platform.Foundation.NSURLRequest
import platform.Foundation.NSURLRequestReloadIgnoringLocalCacheData
import platform.Foundation.NSURLSession
import platform.Foundation.NSURLSessionConfiguration
import platform.Foundation.NSURLSessionTask
import platform.Foundation.NSURLSessionTaskDelegateProtocol
import platform.Foundation.dataTaskWithRequest
import platform.Foundation.setHTTPMethod
import platform.Foundation.setValue
import platform.Network.nw_interface_type_cellular
import platform.Network.nw_interface_type_wifi
import platform.Network.nw_interface_type_other
import platform.Network.nw_interface_type_t
import platform.Network.nw_path_get_status
import platform.Network.nw_path_get_unsatisfied_reason
import platform.Network.nw_path_monitor_cancel
import platform.Network.nw_path_monitor_create
import platform.Network.nw_path_monitor_set_queue
import platform.Network.nw_path_monitor_set_update_handler
import platform.Network.nw_path_monitor_start
import platform.Network.nw_path_monitor_t
import platform.Network.nw_path_status_satisfiable
import platform.Network.nw_path_status_satisfied
import platform.Network.nw_path_unsatisfied_reason_cellular_denied
import platform.Network.nw_path_unsatisfied_reason_wifi_denied
import platform.Network.nw_path_uses_interface_type
import platform.UIKit.UIApplication
import platform.UIKit.UIApplicationDidEnterBackgroundNotification
import platform.UIKit.UIApplicationOpenSettingsURLString
import platform.UIKit.UIApplicationWillEnterForegroundNotification
import platform.darwin.NSObject
import platform.darwin.NSObjectProtocol
import platform.darwin.dispatch_async
import platform.darwin.dispatch_get_main_queue
import platform.posix.CLOCK_MONOTONIC
import platform.posix.clock_gettime_nsec_np
import platform.Foundation.NSTimer

public object IosConnectionMonitor {
    /** A monitor for the whole app. Call [ConnectionMonitor.start] on it to begin. */
    public fun create(config: ConnectionConfig): ConnectionMonitor =
        ConnectionMonitor(config, IosPlatform())
}

internal class IosPlatform : Platform {
    private var pathMonitor: nw_path_monitor_t = null
    private val observers = mutableListOf<NSObjectProtocol>()

    // Unlike systemUptime, this keeps counting while the phone sleeps.
    override fun nowMs(): Long =
        (clock_gettime_nsec_np(CLOCK_MONOTONIC.toUInt()) / 1_000_000u).toLong()

    override fun schedule(delayMs: Long, action: () -> Unit): () -> Unit {
        val timer = NSTimer.scheduledTimerWithTimeInterval(delayMs / 1000.0, false) { action() }
        return { timer.invalidate() }
    }

    override fun onMain(action: () -> Unit) {
        if (NSThread.isMainThread) action() else dispatch_async(dispatch_get_main_queue(), action)
    }

    override fun head(url: String, timeoutMs: Long, callback: (ProbeAnswer) -> Unit) {
        val address = NSURL.URLWithString(url) ?: return callback(ProbeAnswer.None)
        val seconds = timeoutMs / 1000.0
        val request = NSMutableURLRequest.requestWithURL(
            address,
            NSURLRequestReloadIgnoringLocalCacheData,
            seconds,
        ).apply { setHTTPMethod("HEAD") }
        // A new session each time: a pooled connection can look alive after the network is gone.
        val configuration = NSURLSessionConfiguration.ephemeralSessionConfiguration.apply {
            timeoutIntervalForRequest = seconds
            waitsForConnectivity = false
        }
        val session = NSURLSession.sessionWithConfiguration(
            configuration,
            HeadDelegate(callback),
            NSOperationQueue.mainQueue,
        )
        session.dataTaskWithRequest(request).resume()
        session.finishTasksAndInvalidate()
    }

    override fun findSignInPage(
        urls: List<String>,
        timeoutMs: Long,
        callback: (found: Boolean) -> Unit,
    ) = findSignInPageOverHttp(urls, timeoutMs, callback)

    override fun startNetworkUpdates(onChange: (NetworkType) -> Unit) {
        var last: NetworkType? = null
        val monitor = nw_path_monitor_create()
        nw_path_monitor_set_queue(monitor, dispatch_get_main_queue())
        nw_path_monitor_set_update_handler(monitor) { path ->
            val status = nw_path_get_status(path)
            val hasNetwork =
                status == nw_path_status_satisfied || status == nw_path_status_satisfiable
            fun uses(type: nw_interface_type_t) = nw_path_uses_interface_type(path, type)
            val type = when {
                !hasNetwork -> when (nw_path_get_unsatisfied_reason(path)) {
                    nw_path_unsatisfied_reason_cellular_denied,
                    nw_path_unsatisfied_reason_wifi_denied,
                    -> NetworkType.APP_BLOCKED
                    else -> NetworkType.NONE
                }
                uses(nw_interface_type_other) -> NetworkType.VPN
                uses(nw_interface_type_wifi) -> NetworkType.WIFI
                uses(nw_interface_type_cellular) -> NetworkType.MOBILE
                else -> NetworkType.OTHER
            }
            // iOS repeats itself: pass on only a real change of network.
            if (type != last) {
                last = type
                onChange(type)
            }
        }
        nw_path_monitor_start(monitor)
        pathMonitor = monitor
    }

    override fun startLifecycleUpdates(onChange: (foreground: Boolean) -> Unit) {
        observe(UIApplicationDidEnterBackgroundNotification) { onChange(false) }
        observe(UIApplicationWillEnterForegroundNotification) { onChange(true) }
    }

    private fun observe(name: String?, action: () -> Unit) {
        observers += NSNotificationCenter.defaultCenter.addObserverForName(
            name,
            null,
            NSOperationQueue.mainQueue,
        ) { action() }
    }

    override fun openSettings(type: BannerType) {
        val page = NSURL.URLWithString(UIApplicationOpenSettingsURLString) ?: return
        UIApplication.sharedApplication.openURL(page, emptyMap<Any?, Any>(), null)
    }

    override fun stop() {
        pathMonitor?.let(::nw_path_monitor_cancel)
        pathMonitor = null
        observers.forEach(NSNotificationCenter.defaultCenter::removeObserver)
        observers.clear()
    }
}

/** The app's own page has the switch for its mobile data. iOS opens no other page for an app. */
internal actual val settingsBanners: Set<BannerType> = setOf(BannerType.APP_BLOCKED)

private class HeadDelegate(
    private val callback: (ProbeAnswer) -> Unit,
) : NSObject(), NSURLSessionTaskDelegateProtocol {
    override fun URLSession(
        session: NSURLSession,
        task: NSURLSessionTask,
        willPerformHTTPRedirection: NSHTTPURLResponse,
        newRequest: NSURLRequest,
        completionHandler: (NSURLRequest?) -> Unit,
    ) = completionHandler(null) // The redirect itself is the answer.

    override fun URLSession(
        session: NSURLSession,
        task: NSURLSessionTask,
        didCompleteWithError: NSError?,
    ) {
        val response = task.response as? NSHTTPURLResponse
        val error = didCompleteWithError?.takeIf { it.domain == NSURLErrorDomain }?.code
        callback(
            when {
                didCompleteWithError == null && response != null ->
                    ProbeAnswer.Status(response.statusCode.toInt())
                error == NSURLErrorServerCertificateHasBadDate ||
                    error == NSURLErrorServerCertificateNotYetValid -> ProbeAnswer.WrongDate
                error in CERTIFICATE_ERRORS -> ProbeAnswer.InterceptedTls
                else -> ProbeAnswer.None
            },
        )
    }
}

/** Not NSURLErrorSecureConnectionFailed: a weak network gives that too. */
private val CERTIFICATE_ERRORS = setOf(
    NSURLErrorServerCertificateUntrusted,
    NSURLErrorServerCertificateHasUnknownRoot,
    NSURLErrorClientCertificateRejected,
    NSURLErrorClientCertificateRequired,
)
