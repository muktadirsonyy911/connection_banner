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
    /// Joined to no network.
    case offline
    /// Mobile data is on but leads nowhere: often no data left, or a weak signal.
    case mobileNoInternet = "mobile_no_internet"
    /// Joined to a Wi-Fi network that has no internet itself.
    case wifiNoInternet = "wifi_no_internet"
    /// Connected through a VPN that leads nowhere.
    case vpnNoInternet = "vpn_no_internet"
    /// The user or the system keeps this app off the network.
    case appBlocked = "app_blocked"
    /// The phone's date or time is wrong, so no secure connection works.
    case wrongClock = "wrong_clock"
    case serverUnreachable = "server_unreachable"
    case captivePortal = "captive_portal"
    case slow
    /// Shown briefly after an outage the user could have noticed.
    case backOnline = "back_online"

    /// Your words and colour for `offline` serve every other reason for no internet too, until you
    /// set their own.
    var fallback: BannerKind? {
        switch self {
        case .mobileNoInternet, .wifiNoInternet, .vpnNoInternet, .appBlocked, .wrongClock:
            return .offline
        default:
            return nil
        }
    }

    var canRetry: Bool { self != .slow && self != .backOnline }

    /// Whether the app's page in Settings can fix it. iOS lets an app open no other page.
    var hasSettings: Bool { self == .appBlocked }

    var symbol: String {
        switch self {
        case .offline: return "wifi.slash"
        case .mobileNoInternet: return "antenna.radiowaves.left.and.right"
        case .wifiNoInternet: return "wifi.exclamationmark"
        case .vpnNoInternet: return "lock.shield"
        case .appBlocked: return "nosign"
        case .wrongClock: return "clock"
        case .serverUnreachable: return "exclamationmark.icloud"
        case .captivePortal: return "person.badge.key"
        case .slow: return "tortoise"
        case .backOnline: return "wifi"
        }
    }

    var core: ConnectionCore.BannerType {
        switch self {
        case .offline: return .offline
        case .mobileNoInternet: return .mobileNoInternet
        case .wifiNoInternet: return .wifiNoInternet
        case .vpnNoInternet: return .vpnNoInternet
        case .appBlocked: return .appBlocked
        case .wrongClock: return .wrongClock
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
    /// True while a check asked for with `checkNow()` (the banner's "Retry") runs, as long as the
    /// app is not online.
    public var checking = false
}

extension ConnectionState {
    init(core: ConnectionCore.ConnectionState) {
        status = ConnectionStatus(rawValue: core.status.wireName) ?? .connected
        banner = core.banner.flatMap { BannerKind(rawValue: $0.wireName) }
        reconnectCount = Int(core.reconnectCount)
        checking = core.checking
    }
}

/// How often to check, and what counts as slow. The defaults suit most apps. Times in seconds.
public struct ConnectionOptions: Sendable {
    /// Must answer 204 when the internet works.
    public var internetCheckURL = "https://www.gstatic.com/generate_204"
    /// Asked together with `internetCheckURL`, for networks where one of the two is blocked. Must
    /// answer 204 too. Nil asks only the first.
    public var secondCheckURL: String? = "https://cp.cloudflare.com/generate_204"
    /// Some hotspots block https until the user signs in, which looks like "no internet". When the
    /// https checks get no answer on Wi-Fi, this asks the same addresses over plain http. That
    /// request is not encrypted; it carries nothing about the app or the user.
    public var signInPageCheck = true
    public var probeTimeout = 6.0
    public var connectedInterval = 45.0
    public var slowInterval = 20.0
    /// While the server stays down this grows, to at most 30.
    public var problemInterval = 5.0
    /// A check slower than this means "slow"; one within `recoverWithin` ends it.
    public var slowAfter = 2.5
    public var recoverWithin = 1.2
    /// "Slow" too when the median of the last API answers is above this.
    public var apiSlowAfter = 6.0
    public var showSlowBanner = true
    /// Banners never to show, such as `.backOnline`. Each is hidden on its own, and the status
    /// still tells what is wrong.
    public var hiddenBanners: Set<BannerKind> = []
    public var backOnlineDuration = 2.5
    public var minOutageForBackOnline = 2.0

    public init() {}

    func core(serverURL: String?) -> ConnectionCore.ConnectionConfig {
        func ms(_ seconds: Double) -> Int64 { Int64(seconds * 1000) }
        let config = ConnectionCore.ConnectionConfig(serverUrl: serverURL)
        config.internetCheckUrl = internetCheckURL
        config.secondCheckUrl = secondCheckURL
        config.signInPageCheck = signInPageCheck
        config.probeTimeoutMs = ms(probeTimeout)
        config.connectedIntervalMs = ms(connectedInterval)
        config.slowIntervalMs = ms(slowInterval)
        config.problemIntervalMs = ms(problemInterval)
        config.slowAfterMs = ms(slowAfter)
        config.recoverWithinMs = ms(recoverWithin)
        config.apiSlowAfterMs = ms(apiSlowAfter)
        config.showSlowBanner = showSlowBanner
        config.hiddenBanners = Set(hiddenBanners.map(\.core))
        config.backOnlineDurationMs = ms(backOnlineDuration)
        config.minOutageForBackOnlineMs = ms(minOutageForBackOnline)
        return config
    }
}
