import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_scanner/main.dart';
import 'package:student_scanner/services/attendance_service.dart';

void main() {
  // ──────────────────────────────────────────────────────────────────────────
  // AttendanceService unit tests
  // These tests exercise the parsing logic that lives inside the service
  // without touching the network — no mocking framework needed.
  // ──────────────────────────────────────────────────────────────────────────
  group('AttendanceService._extractToken (via scan with network error)', () {
    // We cannot inject an httpClient in the current service design, so we
    // verify that non-JSON QR strings surface a clean failure result rather
    // than throwing an uncaught exception.

    test('returns failure when rawQr is not JSON', () async {
      final result = await AttendanceService.scan(
        rawQr: 'NOT_A_JSON_STRING',
        studentId: 'STU001',
        latitude: 19.0453,
        longitude: 72.8898,
      );
      expect(result.success, isFalse);
      expect(result.message, contains('valid JSON'));
    });

    test('returns failure when rawQr JSON has no token field', () async {
      final result = await AttendanceService.scan(
        rawQr: jsonEncode({'sessionId': 'abc123'}), // token intentionally missing
        studentId: 'STU001',
        latitude: 19.0453,
        longitude: 72.8898,
      );
      expect(result.success, isFalse);
      expect(result.message, contains('"token"'));
    });

    test('returns failure when token is empty string', () async {
      final result = await AttendanceService.scan(
        rawQr: jsonEncode({'token': '', 'sessionId': 'abc123'}),
        studentId: 'STU001',
        latitude: 19.0453,
        longitude: 72.8898,
      );
      expect(result.success, isFalse);
    });

    test('returns network error when token is valid but server unreachable', () async {
      // 10.0.2.2:4000 is unreachable in the test runner → network error path.
      final result = await AttendanceService.scan(
        rawQr: jsonEncode({'token': 'valid.jwt.token', 'sessionId': 'abc'}),
        studentId: 'STU001',
        latitude: 19.0453,
        longitude: 72.8898,
      );
      expect(result.success, isFalse);
      expect(result.message, isNotEmpty);
    });
  });

  // ──────────────────────────────────────────────────────────────────────────
  // AttendanceRecord model test
  // ──────────────────────────────────────────────────────────────────────────
  group('AttendanceRecord.fromJson', () {
    test('parses a complete server record correctly', () {
      final json = {
        'sessionId': 'sess-1',
        'studentId': 'STU-42',
        'classId': 'CS101',
        'timestamp': '2026-07-11T09:00:00.000Z',
      };
      final record = AttendanceRecord.fromJson(json);
      expect(record.sessionId, 'sess-1');
      expect(record.studentId, 'STU-42');
      expect(record.classId, 'CS101');
      expect(record.timestamp, '2026-07-11T09:00:00.000Z');
    });
  });

  // ──────────────────────────────────────────────────────────────────────────
  // Widget / UI tests
  // ──────────────────────────────────────────────────────────────────────────
  group('HomeScreen widget tests', () {
    testWidgets('renders title, subtitle, TextField and Continue button',
        (tester) async {
      await tester.pumpWidget(const StudentScannerApp());

      expect(find.text('Student Attendance'), findsOneWidget);
      expect(find.text('Enter your Student ID to continue'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('shows SnackBar when Continue is tapped with empty field',
        (tester) async {
      await tester.pumpWidget(const StudentScannerApp());
      await tester.tap(find.text('Continue'));
      await tester.pump();
      expect(find.text('Student ID cannot be empty.'), findsOneWidget);
    });

    // NOTE: Navigation to ScannerScreen is not testable in a headless widget
    // test because MobileScanner requires the device camera platform channel.
    // This scenario is covered by integration tests run on a real device/emulator.
  });
}
