import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';

void main() {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set system UI overlay style for seamless aesthetics
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF020617), // Match Slate 950 background
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  runApp(const StudentScannerApp());
}

/// The root of the Student QR Scanner application. Sets global branding and custom dark themes.
class StudentScannerApp extends StatelessWidget {
  const StudentScannerApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student QR Scanner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6366F1), // Indigo
          secondary: Color(0xFF4F46E5), // Royal Blue
          background: Color(0xFF0F172A),
          surface: Color(0xFF1E1B4B),
        ),
        fontFamily: 'Roboto', // Fallback standard high-quality system font
      ),
      home: const HomeScreen(),
    );
  }
}
