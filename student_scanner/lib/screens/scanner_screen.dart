import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/attendance_service.dart';
import '../widgets/scanner_overlay.dart';
import 'result_screen.dart';

/// Screen hosting the live camera feed and QR code detection logic (Phase 2 + 3).
///
/// Flow:
/// 1. Camera streams frames → [MobileScanner] calls [_onDetect] on each barcode.
/// 2. [_isScanned] guard ensures we only process the first detection.
/// 3. Camera is stopped immediately to prevent duplicate calls.
/// 4. [AttendanceService.scan] is awaited; the loading overlay is shown meanwhile.
/// 5. On completion the app navigates to [ResultScreen] with the typed result.
class ScannerScreen extends StatefulWidget {
  /// The Student ID entered by the user on [HomeScreen]; forwarded to the API.
  final String studentId;

  /// The device latitude obtained during location check.
  final double latitude;

  /// The device longitude obtained during location check.
  final double longitude;

  const ScannerScreen({
    super.key,
    required this.studentId,
    required this.latitude,
    required this.longitude,
  });

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  late MobileScannerController _cameraController;

  /// Guards against processing more than one QR frame.
  bool _isScanned = false;

  /// When `true` a loading overlay is shown while the API call is in flight.
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [BarcodeFormat.qrCode],
    );
  }

  @override
  void dispose() {
    _cameraController.dispose();
    super.dispose();
  }

  // ─── QR detection handler ─────────────────────────────────────────────────

  Future<void> _onDetect(BarcodeCapture capture) async {
    // Drop every frame after the first valid scan.
    if (_isScanned) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    setState(() => _isScanned = true);

    final String rawQr = barcode.rawValue!;

    // Print raw QR data to the debug console (kept for development visibility).
    debugPrint('Student ID: ${widget.studentId}');
    debugPrint('Latitude: ${widget.latitude}');
    debugPrint('Longitude: ${widget.longitude}');
    debugPrint('\nQR Raw Data:\n$rawQr');

    // Stop streaming immediately — no more frames processed after this point.
    await _cameraController.stop();

    // Show loading spinner while the HTTP request is in flight.
    if (!mounted) return;
    setState(() => _isLoading = true);

    // Call the service layer; never throws — always returns an AttendanceResult.
    final result = await AttendanceService.scan(
      rawQr: rawQr,
      studentId: widget.studentId,
      latitude: widget.latitude,
      longitude: widget.longitude,
    );

    if (!mounted) return;

    // Navigate to the result screen, replacing this screen in the stack so the
    // user cannot "back" into the scanner while an API result is showing.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          result: result,
          studentId: widget.studentId,
          latitude: widget.latitude,
          longitude: widget.longitude,
        ),
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          // Full-screen camera feed.
          Positioned.fill(
            child: MobileScanner(
              controller: _cameraController,
              onDetect: _onDetect,
            ),
          ),

          // Scanning reticle and instruction label.
          const Positioned.fill(child: ScannerOverlay()),

          // Loading overlay — appears while the HTTP call is in flight.
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  // ─── Sub-builders ─────────────────────────────────────────────────────────

  AppBar _buildAppBar() {
    return AppBar(
      title: const Text(
        'Scan Attendance QR',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 20,
        ),
      ),
      centerTitle: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      actions: [
        // Flash / torch toggle.
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            shape: BoxShape.circle,
          ),
          child: ValueListenableBuilder<MobileScannerState>(
            valueListenable: _cameraController,
            builder: (context, state, _) {
              final isTorchOn = state.torchState == TorchState.on;
              return IconButton(
                icon: Icon(
                  isTorchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                  color: isTorchOn ? const Color(0xFFFBBF24) : Colors.white,
                ),
                onPressed: () => _cameraController.toggleTorch(),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Semi-transparent dark overlay with a centred indigo spinner shown
  /// while [AttendanceService.scan] is awaiting a response.
  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.65),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: Color(0xFF6366F1),
              strokeWidth: 3,
            ),
            SizedBox(height: 20),
            Text(
              'Submitting attendance…',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
