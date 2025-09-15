import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/vendor_login_screen.dart';
import 'screens/vendor_profile_screen.dart';
import 'screens/customer_home_screen.dart';
import 'screens/admin_home_screen.dart';
import 'services/vendor_api.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const VendorFinderApp());
}

class VendorFinderApp extends StatelessWidget {
  const VendorFinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vendor Finder',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const SplashScreen(), // ✅ splash checks login state
      debugShowCheckedModeBanner: false,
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
    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString("phone");
    final userType = prefs.getString("userType");

    await Future.delayed(const Duration(seconds: 1)); // splash delay

    if (!mounted) return; // ✅ check immediately after async

    if (phone != null && userType != null) {
      try {
        final vendor = await getVendorByPhone(phone);

        if (!mounted) return;

        if (vendor.vendorType == "admin") {
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
          );
        } else if (vendor.vendorType == "customer") {
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => CustomerHomeScreen(phone: phone)),
          );
        } else {
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => VendorProfileScreen(vendor: vendor),
            ),
          );
        }
      } catch (e) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const VendorLoginScreen()),
        );
      }
    } else {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const VendorLoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
