import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../widgets/scanner_overlay.dart';

/// Screen hosting the live camera feed and QR code detection logic (Phase 2).
class ScannerScreen extends StatefulWidget {
  final String studentId;

  const ScannerScreen({
    Key? key,
    required this.studentId,
  }) : super(key: key);

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  late MobileScannerController _cameraController;
  bool _isScanned = false;

  @override
  void initState() {
    super.initState();
    // Initialize the controller to capture QR formats and handle speed
    _cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [BarcodeFormat.qrCode],
    );
  }

  @override
  void dispose() {
    // Clean up resources properly when exiting the screen
    _cameraController.dispose();
    super.dispose();
  }

  /// Triggered upon detection of barcodes
  void _onDetect(BarcodeCapture capture) async {
    if (_isScanned) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    setState(() {
      _isScanned = true;
    });

    final String rawData = barcode.rawValue!;

    // Stop camera streaming immediately to avoid processing multiple frames
    await _cameraController.stop();

    // Print to the debug console as per Phase 2 requirements
    debugPrint('Student ID: ${widget.studentId}');
    debugPrint('\nQR Raw Data:\n$rawData');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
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
            color: Colors.black.withOpacity(0.5),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        actions: [
          // Torch (Flash) Toggle Button
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: ValueListenableBuilder<MobileScannerState>(
              valueListenable: _cameraController,
              builder: (context, state, child) {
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
      ),
      body: Stack(
        children: [
          // Full-screen MobileScanner widget
          Positioned.fill(
            child: MobileScanner(
              controller: _cameraController,
              onDetect: _onDetect,
            ),
          ),
          
          // Transparent scan window overlay with beautiful aesthetic markers
          const Positioned.fill(
            child: ScannerOverlay(),
          ),
        ],
      ),
    );
  }
}
