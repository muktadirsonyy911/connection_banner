import ConnectionCore

/// What the app can reach right now.
public enum ConnectionStatus: String, Sendable {
    /// The server answers quickly.
    case connected
    /// The server answers, but slowly.
    case slow
    /// The internet works, but the app's server doesn't answer.
    case serverUnreachable = "server_unreachable"
    /// Joined to a Wi-Fi network that needs a sign-in page first.
    case captivePortal = "captive_portal"
    /// No internet at all: no network, or one that goes nowhere.
    case disconnected

    /// Whether API calls can get through.
    public var isOnline: Bool { self == .connected || self == .slow }
}

/// What the banner says.
public enum BannerKind: String, CaseIterable, Sendable {
    case offline
    case serverUnreachable = "server_unreachable"
    case captivePortal = "captive_portal"
    case slow
    /// Shown briefly after an outage the user could have noticed.
    case backOnline = "back_online"

    var canRetry: Bool { self != .slow && self != .backOnline }

    var symbol: String {
        switch self {
        case .offline: return "wifi.slash"
        case .serverUnreachable: return "exclamationmark.icloud"
        case .captivePortal: return "person.badge.key"
        case .slow: return "tortoise"
        case .backOnline: return "wifi"
        }
    }

    var core: ConnectionCore.BannerType {
        switch self {
        case .offline: return .offline
        case .serverUnreachable: return .serverUnreachable
        case .captivePortal: return .captivePortal
        case .slow: return .slow
        case .backOnline: return .backOnline
        }
    }
}

public struct ConnectionState: Equatable, Sendable {
    public var status: ConnectionStatus = .connected
    /// The banner to show now, or nil for none.
    public var banner: BannerKind?
    /// Goes up by one each time the app gets back online.
    public var reconnectCount = 0
}

extension ConnectionState {
    init(core: ConnectionCore.ConnectionState) {
        status = ConnectionStatus(rawValue: core.status.wireName) ?? .connected
        banner = core.banner.flatMap { BannerKind(rawValue: $0.wireName) }
        reconnectCount = Int(core.reconnectCount)
    }
}

/// How often to check, and what counts as slow. The defaults suit most apps. Times in seconds.
public struct ConnectionOptions: Sendable {
    /// Must answer 204 when the internet works.
    public var internetCheckURL = "https://www.gstatic.com/generate_204"
    public var probeTimeout = 6.0
    public var connectedInterval = 45.0
    public var slowInterval = 20.0
    public var problemInterval = 5.0
    /// A check slower than this means "slow"; one within `recoverWithin` ends it.
    public var slowAfter = 2.5
    public var recoverWithin = 1.2
    /// "Slow" too when the median of the last API answers is above this.
    public var apiSlowAfter = 6.0
    public var showSlowBanner = true
    public var backOnlineDuration = 2.5
    public var minOutageForBackOnline = 2.0

    public init() {}

    func core(serverURL: String?) -> ConnectionCore.ConnectionConfig {
        func ms(_ seconds: Double) -> Int64 { Int64(seconds * 1000) }
        let config = ConnectionCore.ConnectionConfig(serverUrl: serverURL)
        config.internetCheckUrl = internetCheckURL
        config.probeTimeoutMs = ms(probeTimeout)
        config.connectedIntervalMs = ms(connectedInterval)
        config.slowIntervalMs = ms(slowInterval)
        config.problemIntervalMs = ms(problemInterval)
        config.slowAfterMs = ms(slowAfter)
        config.recoverWithinMs = ms(recoverWithin)
        config.apiSlowAfterMs = ms(apiSlowAfter)
        config.showSlowBanner = showSlowBanner
        config.backOnlineDurationMs = ms(backOnlineDuration)
        config.minOutageForBackOnlineMs = ms(minOutageForBackOnline)
        return config
    }
}
