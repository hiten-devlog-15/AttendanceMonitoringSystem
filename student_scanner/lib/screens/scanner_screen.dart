import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../widgets/scanner_overlay.dart';
import 'result_screen.dart';

/// Screen hosting the live camera feed and QR code detection logic.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({Key? key}) : super(key: key);

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  late MobileScannerController _cameraController;
  bool _isScanned = false;

  @override
  void initState() {
    super.initState();
    // Initialize the controller to capture QR formats only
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

    if (!mounted) return;

    // Navigate to the ResultScreen, replacing this scanner screen in navigation stack
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ResultScreen(scannedText: rawData),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.5),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        actions: [
          // Torch Toggle Button
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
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
          const SizedBox(width: 8),
          
          // Camera Facing Switcher (Front/Back)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.flip_camera_ios_rounded, color: Colors.white),
              onPressed: () => _cameraController.switchCamera(),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Stack(
        children: [
          // Live camera stream
          MobileScanner(
            controller: _cameraController,
            onDetect: _onDetect,
          ),
          
          // Transparent scan window and animated guidelines
          const ScannerOverlay(),
        ],
      ),
    );
  }
}
