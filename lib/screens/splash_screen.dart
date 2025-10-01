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
    final session = await SessionHelper.getSession();
    final phone = session["phone"];
    final userType = session["userType"];

    // Let the Lottie animation play for a few seconds
    await Future.delayed(const Duration(seconds: 15));

    if (!mounted) return;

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
