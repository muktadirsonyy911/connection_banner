import ConnectionCore
import Flutter

/// Passes calls to the core's monitor, and its state back.
public class ConnectionBannerPlugin: NSObject, FlutterPlugin {
    private let channel: FlutterMethodChannel
    private var monitor: ConnectionMonitor?

    private init(channel: FlutterMethodChannel) {
        self.channel = channel
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "connection_banner",
            binaryMessenger: registrar.messenger()
        )
        registrar.addMethodCallDelegate(ConnectionBannerPlugin(channel: channel), channel: channel)
    }

    public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
        monitor?.stop()
        monitor = nil
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "start":
            monitor?.stop()  // A hot restart starts again.
            let config = ConnectionConfig.companion.fromMap(
                map: call.arguments as? [String: Any] ?? [:]
            )
            let monitor = IosConnectionMonitor.shared.create(config: config)
            self.monitor = monitor
            monitor.addListener(listener: StateListener { [weak channel] state in
                channel?.invokeMethod("state", arguments: state.toMap())
            })
            monitor.start()
        case "checkNow": monitor?.checkNow()
        case "openSettings":
            if let name = call.arguments as? String, let type = BannerType.companion.of(wireName: name) {
                monitor?.openSettings(type: type)
            }
        case "dismissBanner": monitor?.dismissBanner()
        case "reportNetworkFailure": monitor?.reportNetworkFailure()
        case "reportServerAnswered":
            monitor?.reportServerAnswered(tookMs: (call.arguments as? NSNumber)?.int64Value ?? 0)
        default:
            result(FlutterMethodNotImplemented)
            return
        }
        result(nil)
    }
}

private final class StateListener: ConnectionListener {
    private let onState: (ConnectionState) -> Void

    init(_ onState: @escaping (ConnectionState) -> Void) {
        self.onState = onState
    }

    func onStateChanged(state: ConnectionState) {
        onState(state)
    }
}
