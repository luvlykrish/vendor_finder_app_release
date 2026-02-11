// vendor_login_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'onboarding_manager.dart';
import 'onboarding_splash.dart';
import '../services/vendor_api.dart';
import 'vendor_profile_screen.dart';
import 'admin_home_screen.dart';
import '../models/user_type.dart';
import 'vendor_registration_screen.dart';
import 'customer_registration_screen.dart';
import 'customer_profile_screen.dart';
import '../helpers/otp_helper.dart'; // <-- your helper
import '../helpers/session_helper.dart';

class VendorLoginScreen extends StatefulWidget {
  final UserType? userType;
  const VendorLoginScreen({super.key, this.userType});

  @override
  State<VendorLoginScreen> createState() => _VendorLoginScreenState();
}

class _VendorLoginScreenState extends State<VendorLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool _otpSent = false;
  bool _loading = false;
  String _userType = "vendor";

  int _resendSeconds = 0;
  Timer? _timer;
  String _reqId = "";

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

  Color _getUserTypeColor() => const Color(0xFFED8936);

  // ---------- SEND OTP (via your helper) ----------
  Future<void> _sendOtpMsg91() async {
    final rawPhone = _phoneController.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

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
      // 1) Check if number is registered in your system
      final vendor = await getVendorByPhone(rawPhone);

      if ((vendor.phone).isEmpty) {
        // Number not registered -> redirect to registration page
        if (_userType == "vendor") {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => VendorRegistrationScreen(phone: rawPhone),
            ),
          );
        } else if (_userType == "customer") {
          navigator.push(
            MaterialPageRoute(
              builder: (_) => CustomerRegistrationScreen(phone: rawPhone),
            ),
          );
        } else {
          messenger.showSnackBar(
            const SnackBar(
              content: Text("Number not registered and user type invalid"),
              backgroundColor: Colors.red,
            ),
          );
        }

        setState(() => _loading = false);
        return;
      }

      // 2) Number exists -> call helper (note named params)
      final response = await OtpHelper.sendOTP('91$rawPhone');

      if (response != null && response['type'] == 'success') {
        if (response.containsKey('access-token') ||
            response.containsKey('accessToken')) {
          await _proceedLogin();
        } else {
          // Extract request_id from MSG91 response
          String reqId = response['request_id'] ?? '';
          debugPrint('📝 Extracted Request ID: $reqId');

          setState(() {
            _reqId = reqId;
            _otpSent = true;
            _resendSeconds = 60;
            _loading = false;
          });
          _startResendTimer();
        }
      } else {
        setState(() => _loading = false);
        messenger.showSnackBar(
          const SnackBar(
            content: Text("Failed to send OTP"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e, st) {
      debugPrint('Send OTP error: $e\n$st');
      setState(() => _loading = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed to send OTP: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _startResendTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 0) {
        timer.cancel();
        setState(() {}); // refresh UI
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  // ---------- VERIFY OTP (via your helper) ----------
  Future<void> _verifyOtpMsg91() async {
    final otp = _otpController.text.trim();
    final messenger = ScaffoldMessenger.of(context);

    if (otp.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Enter OTP'), backgroundColor: Colors.red),
      );
      return;
    }

    // Use the same phone value as in _sendOtpMsg91
    String rawPhone = _phoneController.text.trim();
    if (rawPhone.startsWith('+91')) rawPhone = rawPhone.substring(3);

    setState(() => _loading = true);
    try {
      debugPrint('🔐 Verifying OTP with Request ID: $_reqId');
      final response = await OtpHelper.verifyOTP('91$rawPhone', otp, _reqId);

      if (response != null && response['type'] == 'success') {
        // Admin should skip onboarding splash entirely
        if (_userType == "admin") {
          await _proceedLogin();
        } else {
          final seen = await OnboardingManager.hasSeenOnboarding();

          if (!seen) {
            // Show onboarding only first time for vendor/customer
            Navigator.of(context)
                .push(
                  MaterialPageRoute(
                    builder: (_) => OnboardingSplash(
                      userType:
                          _userType, // This will be "vendor" or "customer"
                    ),
                  ),
                )
                .then((_) async {
                  await OnboardingManager.setOnboardingSeen(); // mark as shown
                  await _proceedLogin(); // 👉 proceed login only after closing splash
                });
          } else {
            await _proceedLogin(); // If already seen, just login
          }
        }
      } else {
        await SessionHelper.clearSession();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('OTP verification failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e, st) {
      await SessionHelper.clearSession();
      debugPrint('verifyOTP error: $e\n$st');
      messenger.showSnackBar(
        SnackBar(
          content: Text('Verification failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------- RESEND (wrap your helper) ----------
  Future<void> _resendOtpMsg91() async {
    final messenger = ScaffoldMessenger.of(context);

    if (_reqId.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No OTP request to retry'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final response = await OtpHelper.sendOTP('91$widget.phone');
      if (response != null && response['type'] == 'success') {
        // Update request_id on resend
        String reqId = response['request_id'] ?? '';
        debugPrint('📝 New Request ID on Resend: $reqId');

        setState(() {
          _reqId = reqId;
          _resendSeconds = 60;
        });
        _startResendTimer();
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Resend failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Resend failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------- PROCEED LOGIN ----------
  Future<void> _proceedLogin() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      String rawPhone = _phoneController.text.trim();
      if (rawPhone.startsWith('+91')) rawPhone = rawPhone.substring(3);

      final vendor = await getVendorByPhone(rawPhone);
      debugPrint(
        "user type ----- : $_userType, vendor type: ${vendor.vendorType}",
      );
      // Only save session if vendorType matches login type
      switch (_userType) {
        case "vendor":
          if (vendor.vendorType == "vendor") {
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
          } else {
            await SessionHelper.clearSession();
            messenger.showSnackBar(
              const SnackBar(
                content: Text("This number is not registered as Vendor"),
                backgroundColor: Colors.red,
              ),
            );
          }
          break;

        case "admin":
          if (vendor.vendorType == "admin") {
            await SessionHelper.clearSession();
            await SessionHelper.saveSession(
              vendor.id ?? '',
              vendor.phone,
              "admin",
              vendor.name,
            );
            navigator.pushReplacement(
              MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
            );
          } else {
            await SessionHelper.clearSession();
            messenger.showSnackBar(
              const SnackBar(
                content: Text("This number is not registered as Admin"),
                backgroundColor: Colors.red,
              ),
            );
          }
          break;

        case "customer":
          if (vendor.vendorType == "customer") {
            await SessionHelper.clearSession();
            await SessionHelper.saveSession(
              vendor.id ?? '',
              vendor.phone,
              "customer",
              vendor.name,
            );
            navigator.pushReplacement(
              MaterialPageRoute(
                builder: (_) => CustomerProfileScreen(phone: rawPhone),
              ),
            );
          } else {
            messenger.showSnackBar(
              const SnackBar(
                content: Text("This number is not registered as Customer"),
                backgroundColor: Colors.red,
              ),
            );
          }
          break;

        default:
          messenger.showSnackBar(
            const SnackBar(
              content: Text("Invalid user type selected"),
              backgroundColor: Colors.red,
            ),
          );
      }
    } catch (e, st) {
      debugPrint('proceedLogin error: $e\n$st');
      messenger.showSnackBar(
        SnackBar(
          content: Text("Login failed: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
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
              onPressed: (_loading || (_resendSeconds > 0 && _otpSent))
                  ? null
                  : _sendOtpMsg91,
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
                  : const Text("Send OTP"),
            ),

            if (_otpSent) ...[
              const SizedBox(height: 30),
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Enter OTP",
                  prefixIcon: Icon(Icons.security, color: userTypeColor),
                ),
                maxLength: 6,
              ),
              const SizedBox(height: 10),

              if (_resendSeconds > 0)
                Text(
                  "OTP expires in $_resendSeconds s",
                  style: TextStyle(color: Colors.grey[700]),
                )
              else
                TextButton(
                  onPressed: _loading ? null : _resendOtpMsg91,
                  child: Text(
                    "Resend OTP",
                    style: TextStyle(color: userTypeColor),
                  ),
                ),

              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _verifyOtpMsg91,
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
                    : const Text("Verify & Login"),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
