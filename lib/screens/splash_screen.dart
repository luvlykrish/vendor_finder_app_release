import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../helpers/session_helper.dart';
import '../services/vendor_api.dart';
import 'vendor_profile_screen.dart';
import 'customer_home_screen.dart';
import 'user_type_selection_page.dart';
import 'admin_home_screen.dart';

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
    try {
      final session = await SessionHelper.getSession();
      final phone = session["phone"];
      final userType = session["userType"];

      // Keep splash visible only ~3s
      await Future.delayed(const Duration(seconds: 3));

      if (!mounted) return;

      if (phone != null && userType != null) {
        switch (userType) {
          case "admin":
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
            );
            return;

          case "customer":
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => CustomerHomeScreen(phone: phone),
              ),
            );
            return;

          case "vendor":
            try {
              final vendor = await getVendorByPhone(
                phone,
              ).timeout(const Duration(seconds: 5)); // safety timeout
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => VendorProfileScreen(vendor: vendor),
                ),
              );
            } catch (e) {
              // Vendor fetch failed → fallback to login/selection
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const UserTypeSelectionPage(),
                ),
              );
            }
            return;

          default:
            // Unknown userType → fallback
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const UserTypeSelectionPage()),
            );
            return;
        }
      } else {
        // No session → go to selection
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const UserTypeSelectionPage()),
        );
      }
    } catch (e) {
      // Global error → go to selection
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const UserTypeSelectionPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E1),
      body: SizedBox.expand(
        child: Lottie.asset(
          'assets/animations/ShoppingChecklist.json', // your Lottie file path
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
