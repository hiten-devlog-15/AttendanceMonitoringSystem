import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/attendance_service.dart';
import '../widgets/scanner_overlay.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({Key? key}) : super(key: key);

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  // Controller to manage camera state (flash, camera switch, etc.)
  late MobileScannerController cameraController;
  
  // Flag to prevent multiple concurrent API requests
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
  }

  @override
  void dispose() {
    // Properly dispose of camera resources when leaving the screen
    cameraController.dispose();
    super.dispose();
  }

  /// Handles the detection of a barcode
  void _onDetect(BarcodeCapture capture) async {
    // If an API request is currently in progress, ignore new scans
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? rawValue = barcodes.first.rawValue;
    if (rawValue == null) return;

    // Set processing to true and pause the camera to prevent further scans
    setState(() {
      _isProcessing = true;
    });
    cameraController.stop();

    try {
      // Decode the QR JSON data
      final Map<String, dynamic> qrData = jsonDecode(rawValue);
      final String? token = qrData['token'];

      if (token == null || token.isEmpty) {
        throw const FormatException('Invalid QR code format. Missing token.');
      }

      // Placeholder studentId as requested.
      // Replace with logged-in user's ID when authentication is implemented.
      const String studentId = "student123";

      // Call the backend API
      final response = await AttendanceService.markAttendance(
        token: token,
        studentId: studentId,
      );

      // Show dialog based on the response success state
      if (response.success) {
        _showDialog('Success', response.message, true);
      } else {
        _showDialog('Error', response.message, false);
      }
    } on FormatException catch (_) {
      _showDialog('Invalid QR', 'The scanned QR code is not valid for this system.', false);
    } catch (e) {
      _showDialog('Error', e.toString(), false);
    }
  }

  /// Displays a success or error dialog
  void _showDialog(String title, String message, bool isSuccess) {
    showDialog(
      context: context,
      barrierDismissible: false, // User must tap the button to close
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                isSuccess ? Icons.check_circle : Icons.error,
                color: isSuccess ? Colors.green : Colors.red,
              ),
              const SizedBox(width: 10),
              Text(title),
            ],
          ),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                // Resume scanning when the dialog is dismissed
                setState(() {
                  _isProcessing = false;
                });
                cameraController.start();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        backgroundColor: Colors.blueGrey[900],
        foregroundColor: Colors.white,
        actions: [
          // Flash toggle button
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: cameraController.torchState,
              builder: (context, state, child) {
                switch (state as TorchState) {
                  case TorchState.off:
                    return const Icon(Icons.flash_off, color: Colors.white);
                  case TorchState.on:
                    return const Icon(Icons.flash_on, color: Colors.yellow);
                }
              },
            ),
            iconSize: 32.0,
            onPressed: () => cameraController.toggleTorch(),
          ),
          // Camera switch button
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: cameraController.cameraFacingState,
              builder: (context, state, child) {
                return const Icon(Icons.flip_camera_ios, color: Colors.white);
              },
            ),
            iconSize: 32.0,
            onPressed: () => cameraController.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          // The camera preview
          MobileScanner(
            controller: cameraController,
            onDetect: _onDetect,
          ),
          
          // Modern scanner overlay with transparent cutout
          const ScannerOverlay(),
          
          // Loading indicator overlaid when processing
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 20),
                    Text(
                      'Marking Attendance...',
                      style: TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
