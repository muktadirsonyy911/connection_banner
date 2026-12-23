import 'package:connection_banner/connection_banner.dart';
import 'package:flutter/widgets.dart';

void main() => runApp(const ExampleApp());

/// Shows the state; try flight mode, or an address that doesn't answer.
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  static const String _serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'https://example.com',
  );

  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF15803D),
    builder: ConnectionBanner.init(
      serverUrl: _serverUrl,
      builder: (context, _) => const _Home(),
    ),
  );
}

class _Home extends StatefulWidget {
  const _Home();

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _reloads = 0;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFFFFFFF),
    child: Center(
      child: RetryOnReconnect(
        onRetry: () => setState(() => _reloads++),
        child: ValueListenableBuilder<ConnectionInfo>(
          valueListenable: ConnectionMonitor.instance,
          builder: (context, info, _) => Text(
            '${info.status.name}\nreloaded $_reloads times',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF111111), fontSize: 20),
          ),
        ),
      ),
    ),
  );
}
