import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_scanner/main.dart';
import 'package:student_scanner/screens/scanner_screen.dart';

void main() {
  testWidgets('Student Attendance Phase 2 UI, validation, and navigation test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const StudentScannerApp());

    // Verify that the app title is displayed.
    expect(find.text('Student Attendance'), findsOneWidget);

    // Verify that the subtitle is displayed.
    expect(find.text('Enter your Student ID to continue'), findsOneWidget);

    // Verify that the TextField is present.
    expect(find.byType(TextField), findsOneWidget);

    // Verify that the Continue button is displayed.
    expect(find.text('Continue'), findsOneWidget);

    // Tap Continue without entering anything and check validation.
    await tester.tap(find.text('Continue'));
    await tester.pump(); // Start SnackBar animation.

    // Verify SnackBar with validation error message is shown.
    expect(find.text('Student ID cannot be empty.'), findsOneWidget);

    // Enter a student ID.
    await tester.enterText(find.byType(TextField), 'STU-98765');
    await tester.pump();

    // Tap Continue again.
    await tester.tap(find.text('Continue'));
    
    // We pump the page transition duration (typically 300-400ms) rather than pumpAndSettle,
    // because ScannerScreen contains an infinite/repeating laser sweep animation.
    await tester.pump(const Duration(milliseconds: 600));

    // Verify that ScannerScreen is now displayed by finding its title.
    expect(find.text('Scan Attendance QR'), findsOneWidget);
    expect(find.byType(ScannerScreen), findsOneWidget);
  });
}
