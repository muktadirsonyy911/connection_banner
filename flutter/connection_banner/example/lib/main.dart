import 'package:connection_banner/connection_banner.dart';
import 'package:connection_banner_dio/connection_banner_dio.dart';
import 'package:dio/dio.dart';
// The package supports Flutter versions from before material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

const String serverUrl = 'https://jsonplaceholder.typicode.com';

void main() => runApp(const ExampleApp());

// 1. The banner, over every screen. This is the only step you need.
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    // MaterialApp.router takes the same line.
    builder: ConnectionBanner.init(serverUrl: serverUrl),
    home: const HomeScreen(),
  );
}

// 2. Optional: the banner reacts at once when an API call fails. Add it once,
//    where the app makes its Dio. For package http, use WatchedHttpClient().
final Dio dio = Dio(BaseOptions(baseUrl: serverUrl))
  ..interceptors.add(ConnectionInterceptor());

// 3. Optional: one error view for the whole app. Each screen that shows it
//    loads again by itself when the connection is back.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => RetryOnReconnect(
    onRetry: onRetry,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 4. Optional: the status says why it failed.
        ValueListenableBuilder<ConnectionInfo>(
          valueListenable: ConnectionMonitor.instance,
          builder: (context, info, _) => Text(switch (info.status) {
            ConnectionStatus.disconnected => 'You are offline',
            ConnectionStatus.serverUnreachable => 'Our server is down',
            ConnectionStatus.captivePortal => 'Sign in to this Wi-Fi first',
            _ => "Couldn't load this",
          }),
        ),
        TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}

/// An ordinary screen: it only shows [ErrorView] when its call fails. To try
/// it, turn on airplane mode, tap the refresh button, and turn airplane mode
/// off.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<String> _title = _load();

  Future<String> _load() async {
    final response = await dio.get<Map<String, dynamic>>('/todos/1');
    return response.data!['title'] as String;
  }

  void _reload() => setState(() {
    _title = _load();
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Connection Banner')),
    floatingActionButton: FloatingActionButton(
      onPressed: _reload,
      tooltip: 'Load again',
      child: const Icon(Icons.refresh),
    ),
    body: Center(
      child: FutureBuilder<String>(
        future: _title,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const CircularProgressIndicator();
          }
          if (snapshot.hasError) return ErrorView(onRetry: _reload);
          return Text('Loaded: ${snapshot.requireData}');
        },
      ),
    ),
  );
}
