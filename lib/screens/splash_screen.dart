import 'package:flutter/material.dart';
import 'package:lomoven/screens/customer_profile_screen.dart';
import 'package:lottie/lottie.dart';
import '../helpers/session_helper.dart';
import '../services/vendor_api.dart';
import 'vendor_profile_screen.dart';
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
      debugPrint("SAVED USER TYPE: ${userType ?? 'null'}");
      // Keep splash visible only ~3s
      await Future.delayed(const Duration(seconds: 3));

      if (!mounted) return;

      if (phone != null && userType != null) {
        try {
          // Try to get vendor record (if exists)
          final vendor = await getVendorByPhone(phone);

          if (vendor.vendorType == "vendor") {
            // Vendor found, open vendor profile
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => VendorProfileScreen(vendor: vendor),
              ),
            );
            return;
          } else if (vendor.vendorType == "admin") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
            );
            return;
          } else {
            // vendorType == "customer" or not found → open customer home
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => CustomerProfileScreen(phone: phone),
              ),
            );
            return;
          }
        } catch (e) {
          debugPrint("Splash: Failed to fetch vendor by phone → $e");
          // fallback to previous session-based navigation
          switch (userType) {
            case "admin":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
              );
              break;

            case "vendor":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const UserTypeSelectionPage(),
                ),
              );
              break;

            default:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => CustomerProfileScreen(phone: phone),
                ),
              );
              break;
          }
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
