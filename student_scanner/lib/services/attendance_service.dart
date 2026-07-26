import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Data model
// ─────────────────────────────────────────────────────────────────────────────

/// Represents the attendance record returned by the backend on success.
class AttendanceRecord {
  final String sessionId;
  final String studentId;
  final String classId;
  final String timestamp;

  const AttendanceRecord({
    required this.sessionId,
    required this.studentId,
    required this.classId,
    required this.timestamp,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      sessionId: json['sessionId'] as String,
      studentId: json['studentId'] as String,
      classId: json['classId'] as String,
      timestamp: json['timestamp'] as String,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Result wrapper
// ─────────────────────────────────────────────────────────────────────────────

/// Typed result returned by [AttendanceService.scan].
///
/// [success]  mirrors the `success` field in the API response.
/// [message]  is the human-readable status from the server (or a local error).
/// [record]   is populated only when [success] is `true`.
class AttendanceResult {
  final bool success;
  final String message;
  final AttendanceRecord? record;

  const AttendanceResult({
    required this.success,
    required this.message,
    this.record,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Service
// ─────────────────────────────────────────────────────────────────────────────

/// Handles all communication with the attendance backend.
///
/// Responsibilities:
/// 1. Parse the raw QR string (a JSON payload) to extract the JWT `token`.
/// 2. POST `{ token, studentId, latitude, longitude }` to [ApiConfig.scanEndpoint].
/// 3. Map every known HTTP status code to a typed [AttendanceResult].
/// 4. Catch network and parsing errors and surface them as failure results
///    rather than letting exceptions propagate to the UI layer.
class AttendanceService {
  AttendanceService._(); // Static-only class; no instances needed.

  // Shared [http.Client] for the lifetime of the app.
  // Using a module-level client is more efficient than creating one per call.
  static final http.Client _client = http.Client();

  /// Parses [rawQr] as a JSON object and returns the embedded `token` string.
  ///
  /// Throws [FormatException] if the string is not valid JSON or lacks a
  /// non-empty `token` field — both conditions mean the QR is not from
  /// this attendance system.
  static String _extractToken(String rawQr) {
    late final Map<String, dynamic> payload;
    try {
      payload = jsonDecode(rawQr) as Map<String, dynamic>;
    } catch (_) {
      throw const FormatException('QR code does not contain valid JSON.');
    }

    final token = payload['token'];
    if (token == null || token is! String || token.isEmpty) {
      throw const FormatException(
          'QR code is missing the required "token" field.');
    }
    return token;
  }

  /// Submits a scanned QR code, the student's ID, and the student's current
  /// GPS coordinates to the backend.
  ///
  /// [rawQr]     — the raw string value read from the QR image.
  /// [studentId] — the ID the student entered on [HomeScreen].
  /// [latitude]  — device latitude obtained by [LocationService].
  /// [longitude] — device longitude obtained by [LocationService].
  ///
  /// Returns an [AttendanceResult] for every outcome (including errors);
  /// this method never throws.
  static Future<AttendanceResult> scan({
    required String rawQr,
    required String studentId,
    required double latitude,
    required double longitude,
  }) async {
    // ── 1. Parse the QR payload ────────────────────────────────────────────
    final String token;
    try {
      token = _extractToken(rawQr);
    } on FormatException catch (e) {
      return AttendanceResult(success: false, message: e.message);
    }

    // ── 2. Build and send the HTTP request ────────────────────────────────
    final Uri uri = Uri.parse(ApiConfig.scanEndpoint);
    final Map<String, String> headers = {'Content-Type': 'application/json'};
    final Map<String, dynamic> requestPayload = {
      'token': token,
      'studentId': studentId,
      'latitude': latitude,
      'longitude': longitude,
    };
    final String body = jsonEncode(requestPayload);

    // Phase 4.2: print the exact JSON being sent to the backend.
    debugPrint('[AttendanceService] POST ${ApiConfig.scanEndpoint}');
    debugPrint('[AttendanceService] Request body: $body');

    final http.Response response;
    try {
      response = await _client
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      // Network-level failure: no connection, DNS error, timeout, etc.
      return AttendanceResult(
        success: false,
        message: 'Network error. Please check your connection and try again.',
      );
    }

    // ── 3. Decode and map the server response ─────────────────────────────
    final Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return AttendanceResult(
        success: false,
        message: 'Unexpected server response (status ${response.statusCode}).',
      );
    }

    final serverMessage = json['message'] as String? ?? 'Unknown response.';

    if (response.statusCode == 200) {
      final recordJson = json['record'] as Map<String, dynamic>?;
      return AttendanceResult(
        success: true,
        message: serverMessage,
        record: recordJson != null ? AttendanceRecord.fromJson(recordJson) : null,
      );
    }

    // All non-200 responses are failures; the backend always provides a
    // human-readable `message` field we can surface directly to the user.
    return AttendanceResult(success: false, message: serverMessage);
  }
}
