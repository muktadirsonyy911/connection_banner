import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'banner_icon.dart';
import 'banner_style.dart';
import 'model.dart';
import 'monitor.dart';

/// Builds the app's own banner for [kind] in place of the built-in one.
typedef ConnectionBannerBuilder =
    Widget Function(BuildContext context, BannerKind kind);

/// Watches the connection for the whole app and slides a banner in over
/// every screen, at the top or the bottom. One line in the app:
///
/// ```dart
/// MaterialApp(
///   builder: ConnectionBanner.init(serverUrl: 'https://api.example.com'),
/// )
/// ```
class ConnectionBanner extends StatefulWidget {
  const ConnectionBanner({
    super.key,
    required this.config,
    this.style = const BannerStyle(),
    this.bannerBuilder,
    required this.child,
  });

  /// Read once, when the app starts.
  final ConnectionConfig config;
  final BannerStyle style;
  final ConnectionBannerBuilder? bannerBuilder;
  final Widget child;

  /// For `MaterialApp.builder` (or `CupertinoApp`, `WidgetsApp`). [builder] is
  /// the app's own builder, if it has one.
  static TransitionBuilder init({
    String? serverUrl,
    ConnectionConfig? config,
    BannerStyle style = const BannerStyle(),
    ConnectionBannerBuilder? bannerBuilder,
    TransitionBuilder? builder,
  }) {
    assert(
      serverUrl == null || config == null,
      'Set the serverUrl inside config.',
    );
    return (context, child) => ConnectionBanner(
      config: config ?? ConnectionConfig(serverUrl: serverUrl),
      style: style,
      bannerBuilder: bannerBuilder,
      child: builder?.call(context, child) ?? child ?? const SizedBox.shrink(),
    );
  }

  @override
  State<ConnectionBanner> createState() => _ConnectionBannerState();
}

class _ConnectionBannerState extends State<ConnectionBanner> {
  @override
  void initState() {
    super.initState();
    ConnectionMonitor.instance.start(widget.config);
  }

  @override
  Widget build(BuildContext context) {
    final bool atBottom = widget.style.position == BannerPosition.bottom;
    final double lift = atBottom ? _lift(context) : 0;
    final Alignment edge = atBottom
        ? Alignment.bottomCenter
        : Alignment.topCenter;
    return Stack(
      alignment: edge,
      children: [
        Positioned.fill(child: widget.child),
        Positioned(
          top: atBottom ? null : 0,
          bottom: atBottom ? lift : null,
          left: 0,
          right: 0,
          // Slides out from behind the app's bottom bar, not over it.
          child: ClipRect(
            clipBehavior: lift > 0 ? Clip.hardEdge : Clip.none,
            child: MediaQuery.removePadding(
              context: context,
              removeTop: atBottom,
              removeBottom: lift > 0,
              child: _slot(edge),
            ),
          ),
        ),
      ],
    );
  }

  /// How far above the bottom of the screen the banner sits.
  double _lift(BuildContext context) {
    final double offset = widget.style.bottomOffset;
    return math.max(
      MediaQuery.viewInsetsOf(context).bottom, // the keyboard
      offset > 0 ? offset + MediaQuery.viewPaddingOf(context).bottom : 0,
    );
  }

  Widget _slot(Alignment edge) => ValueListenableBuilder<ConnectionInfo>(
    valueListenable: ConnectionMonitor.instance,
    builder: (context, info, _) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      layoutBuilder: (current, previous) =>
          Stack(alignment: edge, children: [...previous, ?current]),
      transitionBuilder: (child, animation) => _lessMotion(context)
          ? FadeTransition(opacity: animation, child: child)
          : SlideTransition(
              position: Tween(begin: Offset(0, edge.y), end: Offset.zero)
                  .animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            ),
      child: switch (info.banner) {
        null => const SizedBox(width: double.infinity),
        final BannerKind kind => KeyedSubtree(
          key: ValueKey<BannerKind>(kind),
          child:
              widget.bannerBuilder?.call(context, kind) ??
              _Banner(kind: kind, style: widget.style, checking: info.checking),
        ),
      },
    ),
  );
}

/// The phone's own setting. MediaQuery has Android's; iOS has a flag of its own.
bool _lessMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;

/// By the first letter, for Arabic words in an app laid out left to right and
/// the other way round. Else the words come in the wrong order.
TextDirection _directionOf(String text) {
  final int? letter = RegExp(
    r'[A-Za-z\u0080-\uffff]',
  ).firstMatch(text)?[0]?.codeUnitAt(0);
  // Hebrew, Arabic and their relatives.
  return letter != null &&
          (letter >= 0x590 && letter <= 0x8ff ||
              letter >= 0xfb1d && letter <= 0xfeff)
      ? TextDirection.rtl
      : TextDirection.ltr;
}

/// Sits above the app's Navigator, so nothing in it may need an Overlay.
class _Banner extends StatelessWidget {
  const _Banner({
    required this.kind,
    required this.style,
    required this.checking,
  });

  final BannerKind kind;
  final BannerStyle style;
  final bool checking;

  @override
  Widget build(BuildContext context) {
    final String language =
        Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    final BannerText text = style.textOf(kind, language);
    final TextStyle base = const TextStyle(
      // Above the Navigator the inherited style is MaterialApp's fallback:
      // monospace and extra bold.
      inherit: false,
      color: Color(0xFFFFFFFF),
      fontSize: 12,
      fontWeight: FontWeight.w400,
      textBaseline: TextBaseline.alphabetic,
      height: 1.35,
      decoration: TextDecoration.none,
    ).merge(style.textStyle);
    final TextStyle titleStyle = base
        .copyWith(
          fontSize: (base.fontSize ?? 12) + 2,
          fontWeight: FontWeight.w600,
        )
        .merge(style.titleStyle);
    final TextStyle messageStyle = base.merge(style.messageStyle);
    final bool settings = style.settingsButton && kind.hasSettings;
    final String button = settings
        ? style.settingsOf(language)
        : style.retryOf(language);
    return GestureDetector(
      // Taps must not reach the screen underneath.
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      excludeFromSemantics: true,
      child: ColoredBox(
        color: style.colorOf(kind),
        child: SafeArea(
          top: style.position == BannerPosition.top,
          bottom: style.position == BannerPosition.bottom,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4),
            child: Row(
              children: [
                const SizedBox(height: 48),
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Color(0x33FFFFFF),
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: BannerIcon(kind),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    container: true,
                    label:
                        '${text.title}. '
                        '${checking ? style.checkingOf(language) : text.message}',
                    excludeSemantics: true,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text.title,
                          textDirection: _directionOf(text.title),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: titleStyle,
                        ),
                        // "Checking…" takes the place of the message, at the
                        // same height, so nothing moves.
                        Stack(
                          children: [
                            Opacity(
                              opacity: checking ? 0 : 1,
                              child: Text(
                                text.message,
                                textDirection: _directionOf(text.message),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: messageStyle,
                              ),
                            ),
                            if (checking)
                              Text(
                                style.checkingOf(language),
                                textDirection: _directionOf(
                                  style.checkingOf(language),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: messageStyle,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (settings || kind.canRetry)
                  _Tap(
                    label: button,
                    onTap: settings
                        ? () => ConnectionMonitor.instance.openSettings(kind)
                        : ConnectionMonitor.instance.checkNow,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      // Large text must leave room for the message.
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 96),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Opacity(
                            opacity: checking && !settings ? 0.5 : 1,
                            child: Text(button, style: titleStyle),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (style.dismissible && kind != BannerKind.backOnline)
                  _Tap(
                    label: style.dismissOf(language),
                    onTap: ConnectionMonitor.instance.dismissBanner,
                    child: const BannerIcon(null),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A 48-point button that dims while pressed.
class _Tap extends StatefulWidget {
  const _Tap({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Tap> createState() => _TapState();
}

class _TapState extends State<_Tap> {
  bool _pressed = false;

  void _set(bool pressed) => setState(() => _pressed = pressed);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    onTap: widget.onTap,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      child: Opacity(
        opacity: _pressed ? 0.5 : 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(widthFactor: 1, heightFactor: 1, child: widget.child),
        ),
      ),
    ),
  );
}
