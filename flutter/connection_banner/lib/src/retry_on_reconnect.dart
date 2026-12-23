import 'package:flutter/widgets.dart';

import 'monitor.dart';

/// Calls [onRetry] by itself when the app gets back online, so a screen that
/// failed while offline loads again without a tap. Wrap error views in it; it
/// changes nothing on screen.
class RetryOnReconnect extends StatefulWidget {
  const RetryOnReconnect({
    super.key,
    required this.onRetry,
    required this.child,
  });

  final VoidCallback? onRetry;
  final Widget child;

  @override
  State<RetryOnReconnect> createState() => _RetryOnReconnectState();
}

class _RetryOnReconnectState extends State<RetryOnReconnect> {
  int _seen = ConnectionMonitor.instance.value.reconnectCount;

  @override
  void initState() {
    super.initState();
    ConnectionMonitor.instance.addListener(_onChange);
  }

  @override
  void dispose() {
    ConnectionMonitor.instance.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    final int count = ConnectionMonitor.instance.value.reconnectCount;
    if (count == _seen) return;
    _seen = count;
    widget.onRetry?.call();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
