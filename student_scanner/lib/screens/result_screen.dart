import 'package:flutter/material.dart';
import '../services/attendance_service.dart';
import 'scanner_screen.dart';

/// A professional result screen that shows a clear success or error card
/// based on the [AttendanceResult] received from [AttendanceService].
///
/// Success state — green accent, tick icon, session details.
/// Error state   — red accent, warning icon, server message.
class ResultScreen extends StatelessWidget {
  /// The fully-typed result from the attendance API call.
  final AttendanceResult result;

  /// Passed through so "Scan Again" can restart a new scan for the same student.
  final String studentId;

  /// The device latitude obtained during location check.
  final double latitude;

  /// The device longitude obtained during location check.
  final double longitude;

  const ResultScreen({
    super.key,
    required this.result,
    required this.studentId,
    required this.latitude,
    required this.longitude,
  });

  // ─── Colour tokens ─────────────────────────────────────────────────────────
  static const Color _successGreen = Color(0xFF10B981);
  static const Color _successGreenLight = Color(0xFF34D399);
  static const Color _errorRed = Color(0xFFEF4444);
  static const Color _errorRedLight = Color(0xFFFCA5A5);


  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(context),
                const Spacer(),
                _buildResultCard(),
                const Spacer(),
                _buildBottomActions(context),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Top navigation bar ────────────────────────────────────────────────────

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        const SizedBox(width: 16),
        Text(
          result.success ? 'Attendance Marked' : 'Scan Failed',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  // ─── Central result card ───────────────────────────────────────────────────

  Widget _buildResultCard() {
    return result.success ? _buildSuccessCard() : _buildErrorCard();
  }

  Widget _buildSuccessCard() {
    final record = result.record;
    return _CardShell(
      accentColor: _successGreen,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon badge
          _StatusBadge(
            icon: Icons.check_circle_rounded,
            color: _successGreen,
            iconColor: _successGreenLight,
          ),
          const SizedBox(height: 24),

          // Headline
          const Text(
            'Attendance Recorded!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            result.message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(height: 28),

          // Details rows — only when the server returned a record.
          if (record != null) ...[
            _Divider(),
            const SizedBox(height: 20),
            _DetailRow(label: 'Student ID', value: record.studentId),
            const SizedBox(height: 12),
            _DetailRow(label: 'Class', value: record.classId),
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Time',
              // ISO string → readable local time
              value: _formatTimestamp(record.timestamp),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return _CardShell(
      accentColor: _errorRed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon badge
          _StatusBadge(
            icon: Icons.error_rounded,
            color: _errorRed,
            iconColor: _errorRedLight,
          ),
          const SizedBox(height: 24),

          // Headline
          const Text(
            'Could Not Mark Attendance',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 8),

          // Error message from the server / service layer
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _errorRed.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _errorRed.withValues(alpha: 0.25)),
            ),
            child: Text(
              result.message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: _errorRedLight.withValues(alpha: 0.9),
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Bottom action buttons ─────────────────────────────────────────────────

  Widget _buildBottomActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Primary CTA — scan again for the same student.
        _GradientButton(
          label: 'Scan Another QR',
          icon: Icons.qr_code_scanner_rounded,
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => ScannerScreen(
                  studentId: studentId,
                  latitude: latitude,
                  longitude: longitude,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),

        // Secondary — return to student ID entry screen.
        TextButton(
          onPressed: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
          child: Text(
            'Back to Home',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  /// Converts an ISO 8601 timestamp string to a readable local-time string.
  String _formatTimestamp(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      final day = dt.day.toString().padLeft(2, '0');
      final month = dt.month.toString().padLeft(2, '0');
      return '$hour:$minute  ·  $day/$month/${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private reusable sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

/// Glassmorphic card shell with a subtle top accent border.
class _CardShell extends StatelessWidget {
  final Color accentColor;
  final Widget child;

  const _CardShell({required this.accentColor, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 30,
            spreadRadius: 2,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Circular icon badge with a glowing ring matching the accent colour.
class _StatusBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color iconColor;

  const _StatusBadge({
    required this.icon,
    required this.color,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.2), blurRadius: 20, spreadRadius: 2),
        ],
      ),
      child: Icon(icon, color: iconColor, size: 52),
    );
  }
}

/// A subtle horizontal rule styled to fit the dark theme.
class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Divider(color: Colors.white.withValues(alpha: 0.08), thickness: 1);
  }
}

/// A label + value row used inside the success card.
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withValues(alpha: 0.45),
            fontWeight: FontWeight.w500,
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Gradient-filled [ElevatedButton] reused for primary actions.
class _GradientButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _GradientButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white, size: 20),
        label: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
