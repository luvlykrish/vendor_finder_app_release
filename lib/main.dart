import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/splash_screen.dart';
import 'helpers/util_helper.dart';
import 'helpers/responsive_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await UtilHelper.startLocationService();
  runApp(const VendorFinderApp());
}

class VendorFinderApp extends StatelessWidget {
  const VendorFinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lemoven',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF9800),
          primary: const Color(0xFFFF9800),
          secondary: const Color(0xFFFFC107),
          background: const Color(0xFFFFF8E1),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFFF8E1),
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(0xFFFF9800),
          foregroundColor: Colors.white,
          elevation: 0,
          titleTextStyle: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        textTheme: GoogleFonts.poppinsTextTheme(),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF9800),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFFF9800),
            side: const BorderSide(color: Color(0xFFFF9800)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFFFF9800),
          contentTextStyle: TextStyle(color: Colors.white),
        ),
      ),
      home: ResponsiveInitializer(child: const SplashScreen()),
    );
  }
}

/// ✅ ResponsiveInitializer - Initializes ResponsiveHelper on app start
class ResponsiveInitializer extends StatelessWidget {
  final Widget child;

  const ResponsiveInitializer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // Initialize ResponsiveHelper with screen dimensions
    ResponsiveHelper.init(MediaQuery.of(context));

    return child;
  }
}
