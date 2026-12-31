import ConnectionCore
import SwiftUI

/// The edge of the screen the banner sits at.
public enum BannerPosition: Sendable { case top, bottom }

/// The banner's look, place and words.
public struct BannerStyle {
    /// Replaces the words of some banners.
    public var texts: [BannerKind: (title: String, message: String)] = [:]
    /// Replaces the colours of some banners. The text is white.
    public var colors: [BannerKind: Color] = [:]
    /// Language of the built-in words ("en", "bn", "hi", "ar", "es"); nil follows the app.
    public var language: String?
    /// Font, size and weight of the title (one line) and the button.
    public var titleFont: Font = .subheadline.weight(.semibold)
    /// Font, size and weight of the message (up to two lines).
    public var messageFont: Font = .caption
    /// Whether the user may close the banner.
    public var dismissible = true
    /// Whether a banner that Settings can fix has a "Settings" button, in the place of "Retry". The
    /// connection is checked again when the user comes back.
    public var settingsButton = true
    /// At the bottom, the banner moves above the keyboard while that is open.
    public var position = BannerPosition.top
    /// Keeps a `.bottom` banner above the app's own bottom bar: the height of that bar, without
    /// the home indicator. 49 for a tab bar.
    public var bottomOffset: CGFloat = 0

    public init() {}

    var alignment: Alignment { position == .top ? .top : .bottom }

    private var builtIn: ConnectionCore.BannerTexts {
        ConnectionCore.BannerTexts.companion.forLanguage(
            languageTag: language ?? Bundle.main.preferredLocalizations.first ?? "en"
        )
    }

    func text(for kind: BannerKind) -> (title: String, message: String) {
        texts[kind] ?? kind.fallback.flatMap { texts[$0] }
            ?? (builtIn.title(type: kind.core), builtIn.message(type: kind.core))
    }

    var retry: String { builtIn.retry }
    var settings: String { builtIn.settings }
    var checking: String { builtIn.checking }
    var dismiss: String { builtIn.dismiss }

    func color(for kind: BannerKind) -> Color {
        if let color = colors[kind] ?? kind.fallback.flatMap({ colors[$0] }) { return color }
        let argb = UInt32(bitPattern: ConnectionCore.BannerColors().of(type: kind.core))
        return Color(
            red: Double(argb >> 16 & 0xFF) / 255,
            green: Double(argb >> 8 & 0xFF) / 255,
            blue: Double(argb & 0xFF) / 255
        )
    }
}

public extension View {
    /// Watches the connection and slides the banner in over this view. Put it on the
    /// app's root view. A sheet covers it; `ConnectionCenter.showOverlay()` stays above sheets.
    func connectionBanner(
        serverURL: String?,
        options: ConnectionOptions = .init(),
        style: BannerStyle = .init()
    ) -> some View {
        overlay(alignment: style.alignment) { BannerSlot(center: .shared, style: style) }
            .task { ConnectionCenter.shared.start(serverURL: serverURL, options: options) }
    }

    /// Runs `action` each time the app gets back online, to load again what failed.
    func onReconnect(perform action: @escaping () -> Void) -> some View {
        modifier(ReconnectModifier(action: action))
    }
}

private struct ReconnectModifier: ViewModifier {
    let action: () -> Void
    @State private var seen = ConnectionCenter.shared.state.reconnectCount

    func body(content: Content) -> some View {
        content.onReceive(ConnectionCenter.shared.$state) { state in
            if state.reconnectCount != seen {
                seen = state.reconnectCount
                action()
            }
        }
    }
}

/// The place of the banner: empty while there is nothing to say.
struct BannerSlot: View {
    @ObservedObject var center: ConnectionCenter
    let style: BannerStyle
    var onFrame: (CGRect) -> Void = { _ in }
    @State private var keyboard: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The safe area moves the banner above the keyboard; the app's bar is behind that then.
    private var lift: CGFloat {
        style.position == .top ? 0 : max(0, style.bottomOffset - keyboard)
    }

    var body: some View {
        ZStack(alignment: style.alignment) {
            if let kind = center.state.banner {
                BannerView(
                    kind: kind,
                    style: style,
                    checking: center.state.checking,
                    onRetry: center.checkNow,
                    onSettings: { center.openSettings(for: kind) },
                    onDismiss: center.dismissBanner
                )
                .id(kind)
                .transition(
                    reduceMotion
                        ? .opacity
                        : .move(edge: style.position == .top ? .top : .bottom)
                            .combined(with: .opacity)
                )
            }
        }
        .animation(.easeOut(duration: 0.3), value: center.state.banner)
        .background(GeometryReader { proxy in
            Color.clear
                .onAppear { onFrame(proxy.frame(in: .global)) }
                .onChange(of: proxy.frame(in: .global)) { onFrame($0) }
        })
        .padding(.bottom, lift)
        .onReceive(NotificationCenter.default.publisher(
            for: UIResponder.keyboardWillChangeFrameNotification
        )) { note in
            guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
            else { return }
            let screen = (note.object as? UIScreen ?? .main).bounds
            withAnimation(.easeOut(duration: 0.25)) { keyboard = max(0, screen.maxY - frame.minY) }
        }
    }
}

struct BannerView: View {
    let kind: BannerKind
    let style: BannerStyle
    let checking: Bool
    let onRetry: () -> Void
    let onSettings: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        let text = style.text(for: kind)
        let settings = style.settingsButton && kind.hasSettings
        HStack(spacing: 0) {
            Image(systemName: kind.symbol)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 32, height: 32)
                .background(Circle().fill(.white.opacity(0.2)))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(text.title).font(style.titleFont).lineLimit(1)
                // "Checking…" takes the place of the message, at the same height, so nothing moves.
                ZStack(alignment: .topLeading) {
                    Text(text.message).lineLimit(2)
                        .opacity(checking ? 0 : 0.9)
                        .accessibilityHidden(checking)
                    if checking { Text(style.checking).opacity(0.9).lineLimit(1) }
                }
                .font(style.messageFont)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            if settings || kind.canRetry {
                Button(action: settings ? onSettings : onRetry) {
                    Text(settings ? style.settings : style.retry)
                        .font(style.titleFont)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .opacity(checking && !settings ? 0.5 : 1)
            }
            if style.dismissible, kind != .backOnline {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(style.dismiss)
            }
        }
        .buttonStyle(.plain)
        .foregroundColor(.white)
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity)
        .background(style.color(for: kind).ignoresSafeArea(
            .container,
            edges: [style.position == .top ? .top : .bottom, .horizontal]
        ))
        .onChange(of: checking) { checking in
            if checking {
                UIAccessibility.post(notification: .announcement, argument: style.checking)
            }
        }
        .onAppear {
            UIAccessibility.post(
                notification: .announcement,
                argument: "\(text.title). \(text.message)"
            )
        }
    }
}
