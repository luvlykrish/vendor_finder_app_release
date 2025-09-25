import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../helpers/session_helper.dart';
import 'screens/vendor_profile_screen.dart';
import 'screens/customer_home_screen.dart';
import 'screens/user_type_selection_page.dart';
import 'screens/admin_home_screen.dart';
import 'services/vendor_api.dart'; // keep for vendor fetch

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    final session = await SessionHelper.getSession();
    final phone = session["phone"];
    final userType = session["userType"];

    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    // Decide where to go based on stored info
    if (phone != null && userType != null) {
      if (userType == "admin") {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
        );
        return;
      } else if (userType == "customer") {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => CustomerHomeScreen(phone: phone)),
        );
        return;
      } else if (userType == "vendor") {
        final vendor = await getVendorByPhone(phone);
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VendorProfileScreen(vendor: vendor),
          ),
        );
        return;
      }
    }

    // No saved session → go to selection
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const UserTypeSelectionPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
