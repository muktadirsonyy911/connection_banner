import Combine
import SwiftUI
import UIKit

/// The banner in its own window over each scene. The windows exist only while there is a banner,
/// so the app's status bar and rotation are its own the rest of the time.
@MainActor
final class BannerOverlay {
    private let center: ConnectionCenter
    private let style: BannerStyle
    private var windows: [ObjectIdentifier: BannerWindow] = [:]
    private var subscriptions: Set<AnyCancellable> = []

    init(center: ConnectionCenter, style: BannerStyle) {
        self.center = center
        self.style = style
        center.$state.map(\.banner).removeDuplicates()
            .sink { [weak self] banner in self?.update(visible: banner != nil) }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: UIScene.didActivateNotification)
            .sink { [weak self] _ in
                guard let self else { return }
                self.update(visible: self.center.state.banner != nil)
            }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: UIScene.didDisconnectNotification)
            .sink { [weak self] note in
                guard let scene = note.object as? UIScene else { return }
                self?.windows[ObjectIdentifier(scene)] = nil
            }
            .store(in: &subscriptions)
    }

    private func update(visible: Bool) {
        if visible {
            for case let scene as UIWindowScene in UIApplication.shared.connectedScenes
            where scene.session.role == .windowApplication {
                window(for: scene).isHidden = false
            }
        } else {
            // After the banner has slid out.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                guard let self, self.center.state.banner == nil else { return }
                self.windows.values.forEach { $0.isHidden = true }
            }
        }
    }

    private func window(for scene: UIWindowScene) -> BannerWindow {
        let key = ObjectIdentifier(scene)
        if let window = windows[key] { return window }
        let window = BannerWindow(windowScene: scene)
        window.windowLevel = .alert + 1
        window.backgroundColor = .clear
        window.rootViewController = BannerController(
            rootView: AnyView(
                BannerSlot(center: center, style: style)
                    .background(GeometryReader { proxy in
                        Color.clear
                            .onAppear { window.bannerBottom = proxy.frame(in: .global).maxY }
                            .onChange(of: proxy.frame(in: .global).maxY) { window.bannerBottom = $0 }
                    })
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            )
        )
        windows[key] = window
        return window
    }
}

/// Takes touches on the banner only; the rest go to the app underneath.
final class BannerWindow: UIWindow {
    var bannerBottom: CGFloat = 0

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        point.y < bannerBottom && super.point(inside: point, with: event)
    }

    // Never the key window: that would close the app's keyboard.
    override var canBecomeKey: Bool { false }
}

private final class BannerController: UIHostingController<AnyView> {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    /// Rotates only as far as the app itself does.
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        let appWindow = view.window?.windowScene?.windows.first { !($0 is BannerWindow) }
        return appWindow?.rootViewController?.supportedInterfaceOrientations ?? .all
    }
}
