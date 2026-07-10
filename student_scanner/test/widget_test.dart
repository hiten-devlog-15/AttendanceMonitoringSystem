// This is a basic Flutter widget test for the Student QR Scanner app.
import 'package:flutter_test/flutter_test.dart';
import 'package:student_scanner/main.dart';

void main() {
  testWidgets('Student QR Scanner UI smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const StudentScannerApp());

    // Verify that the app title is displayed.
    expect(find.text('Student QR Scanner'), findsOneWidget);

    // Verify that the scan button is displayed.
    expect(find.text('Scan QR Code'), findsOneWidget);
  });
}
