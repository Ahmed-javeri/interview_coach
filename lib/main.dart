import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'InterviewAI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F1117),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7C6FF2),
          onPrimary: Colors.white,
          secondary: Color(0xFFEC4899),
          surface: Color(0xFF1A1D29),
          surfaceContainerLowest: Color(0xFF1A1D29),
          surfaceContainerLow: Color(0xFF22253A),
          onSurface: Colors.white,
          outline: Color(0xFF2E3142),
          error: Color(0xFFEF4444),
        ),
        textTheme: GoogleFonts.poppinsTextTheme(
          ThemeData(brightness: Brightness.dark).textTheme,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F1117),
          elevation: 0,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}