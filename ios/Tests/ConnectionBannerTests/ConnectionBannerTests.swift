import ConnectionCore
import SwiftUI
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
            XCTAssertEqual(mapped?.hasSettings, type.hasSettings)
        }
        XCTAssertEqual(Int(ConnectionCore.BannerType.entries.count), BannerKind.allCases.count)
    }

    func testOptionsReachTheCore() {
        var options = ConnectionOptions()
        options.slowAfter = 1.5
        options.showSlowBanner = false
        options.signInPageCheck = false
        options.hiddenBanners = [.backOnline, .wrongClock]
        let config = options.core(serverURL: "https://api.example.com")
        XCTAssertEqual(config.serverUrl, "https://api.example.com")
        XCTAssertEqual(config.slowAfterMs, 1500)
        XCTAssertFalse(config.showSlowBanner)
        XCTAssertFalse(config.signInPageCheck)
        XCTAssertEqual(config.hiddenBanners, [.backOnline, .wrongClock])
    }

    /// Flutter and React Native send a Bool as an NSNumber.
    func testABoolFromTheBridgesReachesTheCore() {
        let off: [String: Any] = ["signInPageCheck": NSNumber(value: false), "showSlowBanner": false]
        let config = ConnectionCore.ConnectionConfig.companion.fromMap(map: off)
        XCTAssertFalse(config.signInPageCheck)
        XCTAssertFalse(config.showSlowBanner)
        XCTAssertTrue(ConnectionCore.ConnectionConfig.companion.fromMap(map: [:]).signInPageCheck)
    }

    func testDefaultsMatchTheCore() {
        let ours = ConnectionOptions().core(serverURL: nil)
        let core = ConnectionCore.ConnectionConfig(serverUrl: nil)
        XCTAssertEqual(ours.internetCheckUrl, core.internetCheckUrl)
        XCTAssertEqual(ours.secondCheckUrl, core.secondCheckUrl)
        XCTAssertEqual(ours.signInPageCheck, core.signInPageCheck)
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

    /// Where the banner lies in a window, at each edge.
    @MainActor
    func testPosition() {
        ConnectionCenter.shared.state = ConnectionState(status: .disconnected, banner: .offline)
        defer { ConnectionCenter.shared.state = ConnectionState() }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        func place(_ position: BannerPosition, offset: CGFloat = 0) -> CGRect {
            var style = BannerStyle()
            style.position = position
            style.bottomOffset = offset
            var frame = CGRect.zero
            window.rootViewController = UIHostingController(
                rootView: BannerSlot(center: .shared, style: style) { frame = $0 }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: style.alignment)
            )
            window.isHidden = false
            RunLoop.main.run(until: Date().addingTimeInterval(0.5))
            return frame
        }
        let top = place(.top, offset: 49)
        XCTAssertGreaterThan(top.height, 40)
        XCTAssertEqual(top.minY, window.safeAreaInsets.top, accuracy: 1)
        let safeBottom = window.bounds.maxY - window.safeAreaInsets.bottom
        XCTAssertEqual(place(.bottom).maxY, safeBottom, accuracy: 1)
        XCTAssertEqual(place(.bottom, offset: 49).maxY, safeBottom - 49, accuracy: 1)
    }

    /// "Checking…" must not move the banner.
    @MainActor
    func testCheckingKeepsTheHeight() {
        func height(_ kind: BannerKind, checking: Bool) -> CGFloat {
            UIHostingController(rootView: BannerView(
                kind: kind, style: BannerStyle(), checking: checking,
                onRetry: {}, onSettings: {}, onDismiss: {}
            )).sizeThatFits(in: CGSize(width: 360, height: 1000)).height
        }
        for kind in BannerKind.allCases {
            XCTAssertEqual(height(kind, checking: true), height(kind, checking: false), kind.rawValue)
        }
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
