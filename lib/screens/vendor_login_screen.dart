import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/vendor_api.dart';
import 'vendor_profile_screen.dart';
import 'admin_home_screen.dart';
import 'customer_home_screen.dart';

class VendorLoginScreen extends StatefulWidget {
  const VendorLoginScreen({super.key});

  @override
  State<VendorLoginScreen> createState() => _VendorLoginScreenState();
}

class _VendorLoginScreenState extends State<VendorLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String _userType = "vendor";
  String? _verificationId;
  int _resendSeconds = 60;
  Timer? _timer;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ------------------- SEND OTP -------------------
  Future<void> _sendOtpFirebase() async {
    final rawPhone = _phoneController.text.trim();
    if (rawPhone.isEmpty) {
      _showError("Enter mobile number");
      return;
    }

    final phoneNumber =
        '+91$rawPhone'; // <-- Always store in international format

    setState(() {
      _loading = true;
      _otpSent = false;
      _resendSeconds = 60;
    });

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            await _auth.signInWithCredential(credential);
            await _proceedLogin();
          } catch (e) {
            _showError("Auto verification failed: $e");
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() => _loading = false);
          _showError('Verification failed: ${e.message}');
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          setState(() {
            _otpSent = true;
            _verificationId = verificationId; // ✅ save only here
            _loading = false;
          });
          _startResendTimer();
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('OTP sent')));
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          // Do not overwrite _verificationId here, keep the valid one
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showError('Failed to send OTP: $e');
    }
  }

  // ------------------- RESEND TIMER -------------------
  void _startResendTimer() {
    _timer?.cancel();
    _resendSeconds = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendSeconds == 0) {
        timer.cancel();
      } else {
        if (mounted) setState(() => _resendSeconds--);
      }
    });
  }

  // ------------------- VERIFY OTP -------------------
  Future<void> _verifyOtpFirebase() async {
    final smsCode = _otpController.text.trim();

    if (smsCode.isEmpty) {
      _showError('Enter OTP');
      return;
    }
    if (_verificationId == null) {
      _showError('No OTP session found, please resend OTP');
      return;
    }

    setState(() => _loading = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      if (userCredential.user == null) {
        _showError("Firebase user is null after sign-in");
        setState(() => _loading = false);
        return;
      }

      // Proceed to backend check
      await _proceedLogin();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      debugPrint("FirebaseAuthException: code=${e.code}, message=${e.message}");

      switch (e.code) {
        case 'invalid-verification-code':
          _showError('Invalid OTP, please try again');
          break;
        case 'session-expired':
          _showError('OTP session expired, please resend');
          break;
        default:
          _showError('Verification failed: ${e.message}');
      }
    } catch (e, st) {
      if (!mounted) return;
      setState(() => _loading = false);
      debugPrint("Verify OTP error: $e\n$st");
      _showError('Error verifying OTP: $e');
    }
  }

  // ------------------- PROCEED LOGIN -------------------
  Future<void> _proceedLogin() async {
    try {
      final rawPhone = _phoneController.text.trim();

      // 👉 Ensure backend always gets 10-digit phone only
      final cleanPhone = rawPhone.startsWith('+91')
          ? rawPhone.substring(3)
          : rawPhone;

      final vendor = await getVendorByPhone(cleanPhone);

      if (!mounted) return;

      switch (_userType) {
        case "vendor":
          if (vendor.vendorType == "vendor") {
            await _saveSession(cleanPhone, "vendor");
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => VendorProfileScreen(vendor: vendor),
              ),
            );
          } else {
            _showError("This number is not registered as Vendor");
          }
          break;

        case "admin":
          if (vendor.vendorType == "admin") {
            await _saveSession(cleanPhone, "admin");
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
            );
          } else {
            _showError("This number is not registered as Admin");
          }
          break;

        case "customer":
          if (vendor.vendorType == "customer") {
            await _saveSession(cleanPhone, "customer");
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => CustomerHomeScreen(phone: cleanPhone),
              ),
            );
          } else {
            _showError("This number is not registered as Customer");
          }
          break;

        default:
          _showError("Invalid user type selected");
      }
    } catch (e, st) {
      debugPrint("Login error: $e\n$st");
      if (!mounted) return;
      _showError("Login failed: $e");
    } finally {
      setState(() => _loading = false);
    }
  }

  // ------------------- SAVE SESSION -------------------
  Future<void> _saveSession(String phone, String type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("phone", phone);
    await prefs.setString("userType", type);
    await prefs.setBool("loggedIn", true);
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ------------------- UI -------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _userType,
              decoration: const InputDecoration(labelText: "Login as"),
              items: const [
                DropdownMenuItem(value: "vendor", child: Text("Vendor")),
                DropdownMenuItem(value: "admin", child: Text("Admin")),
                DropdownMenuItem(value: "customer", child: Text("Customer")),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _userType = val; // <-- update the state when user selects
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: 'Mobile Number'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _loading ? null : _sendOtpFirebase,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Send OTP'),
                  ),
                ),
              ],
            ),
            if (_otpSent) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _otpController,
                decoration: const InputDecoration(labelText: 'OTP'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              Text(
                _resendSeconds > 0
                    ? 'Resend OTP in $_resendSeconds s'
                    : 'You can resend OTP now',
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loading ? null : _verifyOtpFirebase,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Login'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
