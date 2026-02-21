import 'package:flutter_test/flutter_test.dart';
import 'package:final66104241/main.dart';

void main() {
  testWidgets('App load test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(ElectionVandalismApp());

    // Verify that the title appears
    expect(find.text('รายงานเหตุการณ์ไม่ปกติ'), findsOneWidget);
  });
}
