import 'package:connection_banner/connection_banner.dart';
import 'package:connection_banner_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('starts connected, and shows the banner when offline', (
    tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());
    expect(find.text('Status: connected'), findsOneWidget);
    expect(find.text('No internet connection'), findsNothing);

    ConnectionMonitor.instance.debugSet(
      const ConnectionInfo(
        status: ConnectionStatus.disconnected,
        banner: BannerKind.offline,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Status: disconnected'), findsOneWidget);
    expect(find.text('No internet connection'), findsOneWidget);
  });
}
