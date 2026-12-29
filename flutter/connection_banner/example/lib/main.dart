import 'package:connection_banner/connection_banner.dart';
// The package supports Flutter versions from before material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

const String serverUrl = 'https://jsonplaceholder.typicode.com';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    // This line is all the banner needs.
    builder: ConnectionBanner.init(serverUrl: serverUrl),
    home: const HomeScreen(),
  );
}

/// Optional: a screen that loads again by itself after a reconnect. To see it,
/// turn on airplane mode, tap the button, and turn airplane mode off.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Tells the banner at once when a call fails. For Dio, see
  // connection_banner_dio.
  final WatchedHttpClient _client = WatchedHttpClient();
  late Future<String> _data = _load();

  Future<String> _load() async {
    final response = await _client.get(Uri.parse('$serverUrl/todos/1'));
    if (response.statusCode != 200) {
      throw StateError('The server answered ${response.statusCode}');
    }
    return response.body;
  }

  void _reload() => setState(() {
    _data = _load();
  });

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Connection Banner')),
    floatingActionButton: FloatingActionButton(
      onPressed: _reload,
      tooltip: 'Load again',
      child: const Icon(Icons.refresh),
    ),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The status, for screens that need it.
          ValueListenableBuilder<ConnectionInfo>(
            valueListenable: ConnectionMonitor.instance,
            builder: (context, info, _) => Text('Status: ${info.status.name}'),
          ),
          const SizedBox(height: 24),
          FutureBuilder<String>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const CircularProgressIndicator();
              }
              if (snapshot.hasError) {
                return RetryOnReconnect(
                  onRetry: _reload,
                  child: const Text("Couldn't load"),
                );
              }
              return Text(snapshot.requireData);
            },
          ),
        ],
      ),
    ),
  );
}
