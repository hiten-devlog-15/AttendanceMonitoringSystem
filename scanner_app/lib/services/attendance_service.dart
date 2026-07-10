import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/attendance_response.dart';
import 'api_constants.dart';

class AttendanceService {
  /// Sends the scanned token to the backend to mark attendance.
  /// Throws an exception if the network fails or server responds with 5xx.
  static Future<AttendanceResponse> markAttendance({
    required String token,
    required String studentId,
  }) async {
    final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.scanAttendance}');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'token': token,
          'studentId': studentId, // Currently a placeholder, e.g., "student123"
        }),
      );

      // The backend returns 200, 400, 401, 404, 409, 410. 
      // All of these have a JSON body with { success, message }.
      // We parse the JSON and return the AttendanceResponse object.
      final Map<String, dynamic> responseBody = jsonDecode(response.body);
      return AttendanceResponse.fromJson(responseBody);
    } catch (e) {
      // Catch network errors, socket exceptions, etc.
      throw Exception('Failed to connect to the server. Please check your network.');
    }
  }
}
