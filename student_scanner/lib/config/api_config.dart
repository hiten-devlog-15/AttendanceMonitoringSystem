/// Centralised API configuration for the Student Attendance Scanner app.
///
/// All network constants live here so changing the base URL in one place
/// (e.g. swapping the Android emulator address for a real server IP) is
/// the only edit required across the whole project.
library;

class ApiConfig {
  ApiConfig._(); // Prevent instantiation — this is a pure constants class.

  /// Base URL for the QR Attendance backend.
  ///
  /// Android emulators route `10.0.2.2` to the host machine's `localhost`,
  /// so this reaches a server running on `localhost:4000` during development.
  static const String baseUrl = 'http://10.0.2.2:4000/api';

  /// Endpoint the Flutter app calls when a student scans an attendance QR.
  static const String scanEndpoint = '$baseUrl/attendance/scan';
}
