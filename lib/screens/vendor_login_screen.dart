// vendor_login_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lomoven/helpers/session_helper.dart';
import '../services/vendor_api.dart';
import 'vendor_profile_screen.dart';
import 'admin_home_screen.dart';
import 'customer_home_screen.dart';
import '../models/user_type.dart';
import 'vendor_registration_screen.dart';
import '../helpers/pin_auth_helper.dart';
import 'forgot_pin_screen.dart';
import 'customer_pin_registration_screen.dart';

class VendorLoginScreen extends StatefulWidget {
  final UserType? userType;
  const VendorLoginScreen({super.key, this.userType});

  @override
  State<VendorLoginScreen> createState() => _VendorLoginScreenState();
}

class _VendorLoginScreenState extends State<VendorLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  bool _loading = false;
  String _userType = "vendor";
  bool _showPinInput = false;
  bool _showPin = false;
  String _registeredPhone = '';

  @override
  void initState() {
    super.initState();
    if (widget.userType != null) {
      _userType = _getUserTypeString(widget.userType!);
    }
  }

  String _getUserTypeString(UserType userType) {
    switch (userType) {
      case UserType.customer:
        return 'customer';
      case UserType.vendor:
        return 'vendor';
      case UserType.admin:
        return 'admin';
    }
  }

  void _goToRegistration() {
    if (_userType == "customer") {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const CustomerPinRegistrationScreen(),
        ),
      );
    } else {
      // vendor or admin registration
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              VendorRegistrationScreen(phone: _phoneController.text.trim()),
        ),
      );
    }
  }

  Color _getUserTypeColor() => const Color(0xFFED8936);

  // ---------- PROCEED WITH PIN AUTH ----------
  Future<void> _proceedToAuth() async {
    final rawPhone = _phoneController.text.trim();
    final messenger = ScaffoldMessenger.of(context);

    if (rawPhone.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Enter mobile number"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      // ✅ CHECK LoginDetails collection (not Vendor)
      final registrationCheck = await PinAuthHelper.checkRegistration(
        phone: rawPhone,
      );

      if (registrationCheck == null ||
          registrationCheck['registered'] != true) {
        // ✅ User not registered -> Show error message with Sign Up option
        setState(() => _loading = false);

        _showNotRegisteredDialog(rawPhone);
        return;
      }

      // User exists in LoginDetails, check user type
      final userTypeFromDb = registrationCheck['userType'];

      if (userTypeFromDb != _userType) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              "This number is registered as ${userTypeFromDb?.toString().toUpperCase() ?? 'UNKNOWN'}, "
              "not as ${_userType.toUpperCase()}",
            ),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _loading = false);
        return;
      }

      // User exists and type matches, show PIN input
      setState(() {
        _registeredPhone = rawPhone;
        _showPinInput = true;
        _loading = false;
      });
    } catch (e, st) {
      debugPrint('Auth check error: $e\n$st');
      setState(() => _loading = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // ✅ Show dialog when user not registered
  void _showNotRegisteredDialog(String phone) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Not Registered'),
        content: const Text(
          'You are not registered with us. Please sign up to continue.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _goToRegistration();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFED8936),
            ),
            child: const Text('Sign Up'),
          ),
        ],
      ),
    );
  }

  // ---------- VERIFY PIN AND LOGIN ----------
  Future<void> _verifyPinAndLogin() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final pin = _pinController.text.trim();

    if (pin.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Enter PIN"), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      // Verify PIN
      final response = await PinAuthHelper.loginWithPin(
        phone: _registeredPhone,
        pin: pin,
      );

      if (response != null && response['type'] == 'success') {
        // ✅ PIN verified successfully

        if (_userType == "customer") {
          // Customers go directly to home screen
          await SessionHelper.clearSession();
          await SessionHelper.saveSession(
            _registeredPhone, // Use phone as ID for customers
            _registeredPhone,
            "customer",
            "", // Customer name can be loaded later
          );

          navigator.pushReplacement(
            MaterialPageRoute(
              builder: (_) => CustomerHomeScreen(phone: _registeredPhone),
            ),
          );
        } else if (_userType == "admin") {
          // Admins go directly to admin home
          await SessionHelper.clearSession();
          await SessionHelper.saveSession(
            _registeredPhone,
            _registeredPhone,
            "admin",
            "", // Admin name can be loaded later
          );

          navigator.pushReplacement(
            MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
          );
        } else {
          // ✅ Vendor: Check if vendor profile exists
          try {
            final vendor = await getVendorByPhone(_registeredPhone);

            // Vendor profile exists
            await SessionHelper.clearSession();
            await SessionHelper.saveSession(
              vendor.id ?? '',
              vendor.phone,
              "vendor",
              vendor.name,
            );

            navigator.pushReplacement(
              MaterialPageRoute(
                builder: (_) => VendorProfileScreen(vendor: vendor),
              ),
            );
          } catch (e) {
            // Vendor profile doesn't exist yet - redirect to complete registration
            debugPrint(
              "📝 Vendor profile not found, redirecting to registration...",
            );

            navigator.pushReplacement(
              MaterialPageRoute(
                builder: (_) =>
                    VendorRegistrationScreen(phone: _registeredPhone),
              ),
            );
          }
        }
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text("Invalid PIN"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e, st) {
      debugPrint('PIN verification error: $e\n$st');
      messenger.showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    final userTypeColor = _getUserTypeColor();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('${_userType.toUpperCase()} Login'),
        backgroundColor: userTypeColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const SizedBox(height: 40),
            if (!_showPinInput) ...[
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: "Mobile Number",
                  prefixText: '+91 ',
                  prefixIcon: Icon(Icons.phone, color: userTypeColor),
                ),
                maxLength: 10,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _proceedToAuth,
                style: ElevatedButton.styleFrom(backgroundColor: userTypeColor),
                child: _loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text("Continue"),
              ),
              const SizedBox(height: 15),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _userType == "customer"
                        ? "New customer? "
                        : "New $_userType? ",
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  TextButton(
                    onPressed: _loading ? null : _goToRegistration,
                    child: const Text(
                      "Sign Up",
                      style: TextStyle(
                        color: Color(0xFFED8936),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Text(
                "Enter PIN for +91 $_registeredPhone",
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _pinController,
                keyboardType: TextInputType.number,
                obscureText: !_showPin,
                decoration: InputDecoration(
                  labelText: "PIN",
                  prefixIcon: Icon(Icons.lock, color: userTypeColor),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showPin ? Icons.visibility : Icons.visibility_off,
                      color: userTypeColor,
                    ),
                    onPressed: () {
                      setState(() => _showPin = !_showPin);
                    },
                  ),
                  counterText: "",
                ),
                maxLength: 4,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _verifyPinAndLogin,
                style: ElevatedButton.styleFrom(backgroundColor: userTypeColor),
                child: _loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text("Login"),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ForgotPinScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    "Forgot PIN?",
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  setState(() {
                    _showPinInput = false;
                    _pinController.clear();
                  });
                },
                child: Text("Back", style: TextStyle(color: userTypeColor)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
