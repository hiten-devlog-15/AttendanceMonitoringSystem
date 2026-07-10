import 'package:flutter/material.dart';
import 'screens/qr_scanner_screen.dart';

void main() {
  runApp(const AttendanceScannerApp());
}

class AttendanceScannerApp extends StatelessWidget {
  const AttendanceScannerApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Campus Scanner',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        // Modern UI theme setup
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const QRScannerScreen(),
    );
  }
}
