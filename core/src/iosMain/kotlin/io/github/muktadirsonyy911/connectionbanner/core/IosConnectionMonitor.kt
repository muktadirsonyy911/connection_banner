@file:OptIn(ExperimentalForeignApi::class)

package io.github.muktadirsonyy911.connectionbanner.core

import kotlinx.cinterop.ExperimentalForeignApi
import platform.Foundation.NSError
import platform.Foundation.NSHTTPURLResponse
import platform.Foundation.NSMutableURLRequest
import platform.Foundation.NSNotificationCenter
import platform.Foundation.NSOperationQueue
import platform.Foundation.NSProcessInfo
import platform.Foundation.NSThread
import platform.Foundation.NSURL
import platform.Foundation.NSURLErrorDomain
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
import platform.Network.nw_interface_type_wired
import platform.Network.nw_path_get_status
import platform.Network.nw_path_monitor_cancel
import platform.Network.nw_path_monitor_create
import platform.Network.nw_path_monitor_set_queue
import platform.Network.nw_path_monitor_set_update_handler
import platform.Network.nw_path_monitor_start
import platform.Network.nw_path_monitor_t
import platform.Network.nw_path_status_satisfiable
import platform.Network.nw_path_status_satisfied
import platform.Network.nw_path_uses_interface_type
import platform.UIKit.UIApplicationDidEnterBackgroundNotification
import platform.UIKit.UIApplicationWillEnterForegroundNotification
import platform.darwin.NSObject
import platform.darwin.NSObjectProtocol
import platform.darwin.dispatch_async
import platform.darwin.dispatch_get_main_queue
import platform.Foundation.NSTimer

public object IosConnectionMonitor {
    /** A monitor for the whole app. Call [ConnectionMonitor.start] on it to begin. */
    public fun create(config: ConnectionConfig): ConnectionMonitor =
        ConnectionMonitor(config, IosPlatform())
}

internal class IosPlatform : Platform {
    private var pathMonitor: nw_path_monitor_t = null
    private val observers = mutableListOf<NSObjectProtocol>()

    override fun nowMs(): Long = (NSProcessInfo.processInfo.systemUptime * 1000).toLong()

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

    override fun startNetworkUpdates(onChange: (hasNetwork: Boolean) -> Unit) {
        var last: List<Boolean>? = null
        val monitor = nw_path_monitor_create()
        nw_path_monitor_set_queue(monitor, dispatch_get_main_queue())
        nw_path_monitor_set_update_handler(monitor) { path ->
            val status = nw_path_get_status(path)
            val hasNetwork =
                status == nw_path_status_satisfied || status == nw_path_status_satisfiable
            // iOS repeats itself: pass on only a real change of network.
            val now = listOf(
                hasNetwork,
                nw_path_uses_interface_type(path, nw_interface_type_wifi),
                nw_path_uses_interface_type(path, nw_interface_type_cellular),
                nw_path_uses_interface_type(path, nw_interface_type_wired),
            )
            if (now != last) {
                last = now
                onChange(hasNetwork)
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

    override fun stop() {
        pathMonitor?.let(::nw_path_monitor_cancel)
        pathMonitor = null
        observers.forEach(NSNotificationCenter.defaultCenter::removeObserver)
        observers.clear()
    }
}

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
        callback(
            when {
                didCompleteWithError == null && response != null ->
                    ProbeAnswer.Status(response.statusCode.toInt())
                didCompleteWithError?.domain == NSURLErrorDomain &&
                    didCompleteWithError?.code in CERTIFICATE_ERRORS -> ProbeAnswer.InterceptedTls
                else -> ProbeAnswer.None
            },
        )
    }
}

/** NSURLErrorClientCertificateRequired (-1206) to NSURLErrorSecureConnectionFailed (-1200). */
private val CERTIFICATE_ERRORS = -1206L..-1200L
