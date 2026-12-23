import 'package:connection_banner_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('starts connected', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    expect(find.textContaining('connected'), findsOneWidget);
  });
}
