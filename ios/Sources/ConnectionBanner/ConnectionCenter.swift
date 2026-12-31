import Combine
import ConnectionCore
import Foundation

/// Watches the connection for the whole app.
///
/// SwiftUI apps only need `.connectionBanner(serverURL:)`. UIKit apps call, at launch:
///
///     ConnectionCenter.shared.start(serverURL: "https://api.example.com")
///     ConnectionCenter.shared.showOverlay()
@MainActor
public final class ConnectionCenter: ObservableObject {
    public nonisolated static let shared = ConnectionCenter()

    @Published public internal(set) var state = ConnectionState()

    private var monitor: ConnectionCore.ConnectionMonitor?
    private var overlay: BannerOverlay?

    private nonisolated init() {}

    /// Starts watching. Later calls change nothing.
    public func start(serverURL: String?, options: ConnectionOptions = .init()) {
        guard monitor == nil else { return }
        let monitor = IosConnectionMonitor.shared.create(config: options.core(serverURL: serverURL))
        self.monitor = monitor
        monitor.addListener(listener: StateListener { [weak self] in self?.state = $0 })
        monitor.start()
    }

    /// Shows the banner in a window above every screen, sheets and alerts included.
    public func showOverlay(style: BannerStyle = .init()) {
        guard overlay == nil else { return }
        overlay = BannerOverlay(center: self, style: style)
    }

    /// Checks the connection now (the banner's "Retry").
    public func checkNow() { monitor?.checkNow() }

    /// Opens the app's page in Settings, if that can fix `kind`: only for `.appBlocked`, where it
    /// has the switch for mobile data.
    public func openSettings(for kind: BannerKind) { monitor?.openSettings(type: kind.core) }

    /// Hides the banner until the status changes.
    public func dismissBanner() { monitor?.dismissBanner() }

    /// Tell it that an API call got no answer because of the network.
    public nonisolated func reportNetworkFailure() {
        Task { @MainActor in self.monitor?.reportNetworkFailure() }
    }

    /// Tell it that the server answered an API call (any HTTP status).
    public nonisolated func reportServerAnswered(after seconds: TimeInterval) {
        Task { @MainActor in self.monitor?.reportServerAnswered(tookMs: Int64(seconds * 1000)) }
    }

    /// Reports `error` if it means the network failed; ignores a cancel or a bad answer.
    public nonisolated func report(_ error: Error) {
        if error.isNetworkFailure { reportNetworkFailure() }
    }
}

private final class StateListener: ConnectionCore.ConnectionListener {
    private let onState: @MainActor (ConnectionState) -> Void

    init(_ onState: @escaping @MainActor (ConnectionState) -> Void) {
        self.onState = onState
    }

    func onStateChanged(state: ConnectionCore.ConnectionState) {
        let state = ConnectionState(core: state)
        // The core calls listeners on the main thread.
        MainActor.assumeIsolated { onState(state) }
    }
}

public extension URLSession {
    /// `data(for:)` that also tells the banner what the call saw. Use it for calls to the app's
    /// own server only.
    func watchedData(for request: URLRequest) async throws -> (Data, URLResponse) {
        let start = ProcessInfo.processInfo.systemUptime
        do {
            let result = try await data(for: request)
            if let code = (result.1 as? HTTPURLResponse)?.statusCode, 502...504 ~= code {
                // A gateway whose server is down.
                ConnectionCenter.shared.reportNetworkFailure()
            } else {
                ConnectionCenter.shared.reportServerAnswered(
                    after: ProcessInfo.processInfo.systemUptime - start
                )
            }
            return result
        } catch {
            ConnectionCenter.shared.report(error)
            throw error
        }
    }
}

public extension Error {
    /// Whether a request got no answer because of the network.
    var isNetworkFailure: Bool {
        guard let code = (self as? URLError)?.code else { return false }
        switch code {
        case .timedOut, .cannotFindHost, .cannotConnectToHost, .networkConnectionLost,
             .dnsLookupFailed, .notConnectedToInternet, .dataNotAllowed,
             .internationalRoamingOff, .callIsActive, .secureConnectionFailed,
             .serverCertificateUntrusted, .serverCertificateHasBadDate,
             .serverCertificateHasUnknownRoot, .serverCertificateNotYetValid:
            return true
        default:
            return false
        }
    }
}
