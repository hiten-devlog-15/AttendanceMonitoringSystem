import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/location_service.dart';
import 'scanner_screen.dart';

/// The entry screen of the Student QR Scanner application (Phase 1 & 2).
/// Prompts the user to enter their Student ID, validates it, and routes to ScannerScreen.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _idController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  /// `true` while location permission is being requested and GPS fix obtained.
  /// Disables the Continue button and shows a spinner to prevent double-taps.
  bool _isLoading = false;

  @override
  void dispose() {
    _idController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Handles Student ID validation, requests location permission, obtains the
  /// device's current coordinates, and navigates to [ScannerScreen].
  ///
  /// Flow (Phase 4.1):
  /// 1. Validate that [_idController] is non-empty.
  /// 2. Show a loading spinner on the button.
  /// 3. Call [LocationService.getCurrentLocation].
  /// 4. On success: debugPrint the coordinates, then open [ScannerScreen].
  /// 5. On failure: show a professional [AlertDialog] and stay on this screen.
  Future<void> _handleContinue() async {
    final studentId = _idController.text.trim();
    if (studentId.isEmpty) {
      // Show custom styled modern Material 3 SnackBar
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.error_outline_rounded, color: Colors.white),
              SizedBox(width: 12),
              Text(
                'Student ID cannot be empty.',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFEF4444), // Vibrant Red
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      // Re-focus the text field for better UX
      _focusNode.requestFocus();
      return;
    }

    // Print the entered value to the debug console as required in Phase 1.
    debugPrint('Student ID: $studentId');

    // Show spinner on the Continue button while we fetch location.
    setState(() => _isLoading = true);

    final LocationResult locationResult =
        await LocationService.getCurrentLocation();

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!locationResult.success) {
      // Determine the right action button depending on failure reason.
      final bool openSettings =
          locationResult.failure == LocationFailureReason.permissionDeniedForever;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1E1B4B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: const Color(0xFF6366F1).withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          title: Row(
            children: [
              Icon(
                locationResult.failure == LocationFailureReason.serviceDisabled
                    ? Icons.location_off_rounded
                    : Icons.location_disabled_rounded,
                color: const Color(0xFFFBBF24),
                size: 26,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Location Required',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            locationResult.message,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'Dismiss',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (openSettings)
              ElevatedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  openAppSettings(); // Opens device app-settings page.
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Open Settings',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      );
      return; // Do NOT open the scanner.
    }

    // Location obtained successfully — open the QR scanner exactly as before.
    final position = locationResult.position!;
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ScannerScreen(
          studentId: studentId,
          latitude: position.latitude,
          longitude: position.longitude,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // Premium gradient background matching the global styling theme
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F172A), // Slate 900
              Color(0xFF1E1B4B), // Indigo 950
              Color(0xFF020617), // Slate 950
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 20),
                        
                        // Header section containing titles
                        _buildHeader(),
                        
                        // Input card section
                        _buildInputForm(),
                        
                        // Footer signature
                        _buildFooter(),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// App Title and Subtitle section.
  Widget _buildHeader() {
    return Column(
      children: [
        // App logo or branding badge
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF6366F1).withValues(alpha: 0.15),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF6366F1).withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: const Icon(
            Icons.school_rounded,
            color: Color(0xFF818CF8),
            size: 40,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Student Attendance',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Enter your Student ID to continue',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            color: Colors.white.withValues(alpha: 0.6),
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  /// The interactive card housing the TextField and Submit button.
  Widget _buildInputForm() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTextField(),
          const SizedBox(height: 24),
          _buildContinueButton(),
        ],
      ),
    );
  }

  /// The input text field widget.
  Widget _buildTextField() {
    return TextField(
      controller: _idController,
      focusNode: _focusNode,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 16,
      ),
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _handleContinue(),
      decoration: InputDecoration(
        hintText: 'Enter Student ID',
        hintStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.4),
        ),
        prefixIcon: const Icon(
          Icons.badge_outlined,
          color: Color(0xFF818CF8),
        ),
        filled: true,
        fillColor: const Color(0xFF0F172A).withValues(alpha: 0.6),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFF6366F1), // Glow indigo
            width: 2.0,
          ),
        ),
      ),
    );
  }

  /// The continue button widget styled with a gradient background.
  ///
  /// Shows a [CircularProgressIndicator] while [_isLoading] is true to give
  /// clear feedback during the location permission / GPS fetch phase.
  Widget _buildContinueButton() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF6366F1), // Indigo
            Color(0xFF4F46E5), // Royal Blue
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        // Disable the button while location is being fetched.
        onPressed: _isLoading ? null : _handleContinue,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : const Text(
                'Continue',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }

  /// Simple footer copyright/attribution.
  Widget _buildFooter() {
    return Column(
      children: [
        const SizedBox(height: 20),
        Text(
          'Powered by student attendance system',
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.3),
          ),
        ),
      ],
    );
  }
}
