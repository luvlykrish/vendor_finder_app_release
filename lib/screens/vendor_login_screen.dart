import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/vendor_api.dart';
import 'vendor_profile_screen.dart';
import 'admin_home_screen.dart';
import 'customer_home_screen.dart';
import '../models/user_type.dart';
// Add this enum at the top of your file or in a separate file

class VendorLoginScreen extends StatefulWidget {
  final UserType? userType; // Accept user type from selection page

  const VendorLoginScreen({super.key, this.userType});

  @override
  State<VendorLoginScreen> createState() => _VendorLoginScreenState();
}

class _VendorLoginScreenState extends State<VendorLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String _userType = "vendor"; // Default value
  String? _verificationId;
  int _resendSeconds = 60;
  Timer? _timer;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    // Set user type based on parameter from selection page
    if (widget.userType != null) {
      _userType = _getUserTypeString(widget.userType!);
    }
  }

  // Convert enum to string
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

  // Get color based on user type
  Color _getUserTypeColor() {
    switch (_userType) {
      case 'customer':
        return Color(0xFFED8936);
      case 'vendor':
        return Color(0xFFED8936);
      case 'admin':
        return Color(0xFFED8936);
      default:
        return Color(0xFFED8936);
    }
  }

  // Get icon based on user type
  IconData _getUserTypeIcon() {
    switch (_userType) {
      case 'customer':
        return Icons.person_outline;
      case 'vendor':
        return Icons.store;
      case 'admin':
        return Icons.admin_panel_settings;
      default:
        return Icons.person;
    }
  }

  // ------------------- SEND OTP -------------------
  Future<void> _sendOtpFirebase() async {
    final rawPhone = _phoneController.text.trim();
    if (rawPhone.isEmpty) {
      _showError("Enter mobile number");
      return;
    }

    final phoneNumber = '+91$rawPhone';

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
            _verificationId = verificationId;
            _loading = false;
          });
          _startResendTimer();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('OTP sent to +91$rawPhone'),
              backgroundColor: _getUserTypeColor(),
            ),
          );
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          // Do not overwrite _verificationId here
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red[400]),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ------------------- UI -------------------
  @override
  Widget build(BuildContext context) {
    final userTypeColor = _getUserTypeColor();
    final userTypeIcon = _getUserTypeIcon();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('${_userType.toUpperCase()} Login'),
        backgroundColor: userTypeColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // User Type Indicator Card
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: userTypeColor.withOpacity(0.1),
                      blurRadius: 10,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: userTypeColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(userTypeIcon, color: userTypeColor, size: 30),
                    ),
                    SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Logging in as',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            _userType.toUpperCase(),
                            style: TextStyle(
                              color: userTypeColor,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Option to change user type if not coming from selection page
                    if (widget.userType == null)
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert, color: userTypeColor),
                        onSelected: (String value) {
                          setState(() {
                            _userType = value;
                          });
                        },
                        itemBuilder: (BuildContext context) => [
                          PopupMenuItem(value: "vendor", child: Text("Vendor")),
                          PopupMenuItem(value: "admin", child: Text("Admin")),
                          PopupMenuItem(
                            value: "customer",
                            child: Text("Customer"),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              SizedBox(height: 30),

              // Phone Number Input
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: 'Mobile Number',
                    prefixText: '+91 ',
                    prefixIcon: Icon(Icons.phone, color: userTypeColor),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                ),
              ),

              SizedBox(height: 20),

              // Send OTP Button
              ElevatedButton(
                onPressed: _loading ? null : _sendOtpFirebase,
                style: ElevatedButton.styleFrom(
                  backgroundColor: userTypeColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 3,
                ),
                child: _loading
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.sms),
                          SizedBox(width: 8),
                          Text('Send OTP', style: TextStyle(fontSize: 16)),
                        ],
                      ),
              ),

              // OTP Section
              if (_otpSent) ...[
                SizedBox(height: 30),

                // OTP Input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextFormField(
                    controller: _otpController,
                    decoration: InputDecoration(
                      labelText: 'Enter OTP',
                      prefixIcon: Icon(Icons.security, color: userTypeColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                  ),
                ),

                SizedBox(height: 15),

                // Resend Timer
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: userTypeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.timer, color: userTypeColor, size: 18),
                      SizedBox(width: 8),
                      Text(
                        _resendSeconds > 0
                            ? 'Resend OTP in $_resendSeconds seconds'
                            : 'You can resend OTP now',
                        style: TextStyle(
                          color: userTypeColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 20),

                // Verify Button
                ElevatedButton(
                  onPressed: _loading ? null : _verifyOtpFirebase,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: userTypeColor,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    elevation: 3,
                  ),
                  child: _loading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.login),
                            SizedBox(width: 8),
                            Text(
                              'Verify & Login',
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                ),

                // Resend Button
                if (_resendSeconds == 0)
                  TextButton(
                    onPressed: _sendOtpFirebase,
                    child: Text(
                      'Resend OTP',
                      style: TextStyle(
                        color: userTypeColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
