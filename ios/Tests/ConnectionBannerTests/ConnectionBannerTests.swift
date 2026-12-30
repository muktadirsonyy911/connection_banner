import ConnectionCore
import XCTest
@testable import ConnectionBanner

final class ConnectionBannerTests: XCTestCase {
    /// The Swift enums are matched to the core's by name: every one must have a partner.
    func testEveryCoreValueMaps() {
        for status in ConnectionCore.ConnectionStatus.entries {
            let mapped = ConnectionBanner.ConnectionStatus(rawValue: status.wireName)
            XCTAssertEqual(mapped?.isOnline, status.isOnline, status.wireName)
        }
        for type in ConnectionCore.BannerType.entries {
            let mapped = BannerKind(rawValue: type.wireName)
            XCTAssertEqual(mapped?.core, type)
            XCTAssertEqual(mapped?.canRetry, type.canRetry)
        }
        XCTAssertEqual(Int(ConnectionCore.BannerType.entries.count), BannerKind.allCases.count)
    }

    func testOptionsReachTheCore() {
        var options = ConnectionOptions()
        options.slowAfter = 1.5
        options.showSlowBanner = false
        let config = options.core(serverURL: "https://api.example.com")
        XCTAssertEqual(config.serverUrl, "https://api.example.com")
        XCTAssertEqual(config.slowAfterMs, 1500)
        XCTAssertFalse(config.showSlowBanner)
    }

    func testDefaultsMatchTheCore() {
        let ours = ConnectionOptions().core(serverURL: nil)
        let core = ConnectionCore.ConnectionConfig(serverUrl: nil)
        XCTAssertEqual(ours.internetCheckUrl, core.internetCheckUrl)
        XCTAssertEqual(ours.secondCheckUrl, core.secondCheckUrl)
        XCTAssertEqual(ours.probeTimeoutMs, core.probeTimeoutMs)
        XCTAssertEqual(ours.connectedIntervalMs, core.connectedIntervalMs)
        XCTAssertEqual(ours.slowIntervalMs, core.slowIntervalMs)
        XCTAssertEqual(ours.problemIntervalMs, core.problemIntervalMs)
        XCTAssertEqual(ours.slowAfterMs, core.slowAfterMs)
        XCTAssertEqual(ours.recoverWithinMs, core.recoverWithinMs)
        XCTAssertEqual(ours.apiSlowAfterMs, core.apiSlowAfterMs)
        XCTAssertEqual(ours.backOnlineDurationMs, core.backOnlineDurationMs)
        XCTAssertEqual(ours.minOutageForBackOnlineMs, core.minOutageForBackOnlineMs)
    }

    func testTexts() {
        var style = BannerStyle()
        style.language = "bn-BD"
        XCTAssertEqual(style.text(for: .offline).title, "ইন্টারনেট সংযোগ নেই")
        style.texts[.offline] = ("No net", "Try later")
        XCTAssertEqual(style.text(for: .offline).title, "No net")
        XCTAssertEqual(style.text(for: .wifiNoInternet).title, "No net")
        style.texts[.wifiNoInternet] = ("Wi-Fi", "")
        XCTAssertEqual(style.text(for: .wifiNoInternet).title, "Wi-Fi")
    }

    func testEveryKindHasAnIcon() {
        for kind in BannerKind.allCases {
            XCTAssertNotNil(UIImage(systemName: kind.symbol), kind.symbol)
        }
    }

    func testNetworkFailures() {
        XCTAssertTrue(URLError(.notConnectedToInternet).isNetworkFailure)
        XCTAssertTrue(URLError(.timedOut).isNetworkFailure)
        XCTAssertFalse(URLError(.cancelled).isNetworkFailure)
        XCTAssertFalse(URLError(.badServerResponse).isNetworkFailure)
    }

    /// The real monitor against a port nobody listens on. The internet check goes there too, so
    /// the test needs no network.
    @MainActor
    func testRealMonitorSeesAnUnreachableServer() async throws {
        let config = ConnectionCore.ConnectionConfig(serverUrl: "http://127.0.0.1:9")
        config.internetCheckUrl = "http://127.0.0.1:9"
        config.secondCheckUrl = nil
        let monitor = IosConnectionMonitor.shared.create(config: config)
        monitor.start()
        defer { monitor.stop() }
        for _ in 0..<600 where monitor.state.status.isOnline {
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        XCTAssertEqual(monitor.state.status, .disconnected)
    }
}
