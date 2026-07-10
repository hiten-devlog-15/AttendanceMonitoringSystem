class AttendanceResponse {
  final bool success;
  final String message;

  AttendanceResponse({
    required this.success,
    required this.message,
  });

  /// Factory constructor to create a model from the JSON response
  factory AttendanceResponse.fromJson(Map<String, dynamic> json) {
    return AttendanceResponse(
      // Ensure boolean fallback
      success: json['success'] ?? false, 
      // Ensure string fallback
      message: json['message'] ?? 'Unknown error occurred', 
    );
  }
}
