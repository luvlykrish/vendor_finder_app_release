import 'dart:async';
import 'package:flutter/material.dart';
import '../models/vendor.dart';
import '../services/vendor_api.dart';
import '../helpers/otp_helper.dart'; // ✅ Use our OTP helper
import 'package:shared_preferences/shared_preferences.dart';
import 'customer_home_screen.dart';

class CustomerRegistrationScreen extends StatefulWidget {
  final String phone;
  const CustomerRegistrationScreen({super.key, required this.phone});

  @override
  State<CustomerRegistrationScreen> createState() =>
      _CustomerRegistrationScreenState();
}

class _CustomerRegistrationScreenState
    extends State<CustomerRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _otpController = TextEditingController();
  final _countryController = TextEditingController(text: '+91');

  bool _otpVerified = false;
  bool _isLoading = false;
  bool _agreed = false;
  bool _otpSent = false;
  int _resendSeconds = 0;
  Timer? _timer;
  String _reqId = "";
  @override
  void dispose() {
    _nameController.dispose();
    _otpController.dispose();
    _countryController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  // Instantiate your helper (replace with real credentials)
  final OtpHelper _otpHelper = OtpHelper(
    widgetId: '356974736a7a343432393638',
    tokenAuth: '470043T6QhcxFaleC68cefca5P1',
  );

  // ----------------- OTP Methods -----------------
  Future<void> _sendOtp() async {
    setState(() => _isLoading = true);

    try {
      final response = await _otpHelper.sendOTP(
        identifier: '91${widget.phone}',
        context: context,
      );

      if (response != null && response['type'] == 'success') {
        // Extract reqId
        String reqId = '';
        if (response['message'] is String) {
          reqId = response['message'];
        } else if (response['data'] != null &&
            response['data']['reqId'] != null) {
          reqId = response['data']['reqId'];
        }

        setState(() {
          _reqId = reqId;
          _otpSent = true;
          _resendSeconds = 60;
        });
        _startResendTimer();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('OTP sent'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        _showError('Failed to send OTP');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send OTP: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  Future<void> _resendOtp() async {
    if (_reqId.isEmpty) {
      _showError('No OTP request to retry');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final response = await _otpHelper.resendOTP(
        reqId: _reqId,
        context: context,
      );
      if (response != null && response['type'] == 'success') {
        setState(() => _resendSeconds = 60);
        _startResendTimer();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('OTP resent'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        _showError('Failed to resend OTP');
      }
    } catch (e) {
      _showError('Resend failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<bool> _verifyOtp() async {
    if (_otpController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter OTP'), backgroundColor: Colors.red),
      );
      return false;
    }

    setState(() => _isLoading = true);
    try {
      final verified = await _otpHelper.verifyOTP(
        reqId: _reqId,
        otp: _otpController.text.trim(),
        context: context,
      );

      if (verified != null && verified['type'] == 'success' && mounted) {
        setState(() => _otpVerified = true);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('customer_otp_verified', true);
        return true;
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid or expired OTP'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return false;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('OTP verification failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ----------------- Registration -----------------
  Future<void> _register() async {
    if (!_otpVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please verify OTP first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return;
    }

    setState(() => _isLoading = true);

    final customer = Vendor(
      name: _nameController.text.trim(),
      phone: widget.phone,
      latitude: 0.0,
      longitude: 0.0,
      available: true,
      vendorType: 'customer',
      category: 'other',
    );

    try {
      await registerVendor(customer);
      await _saveSession(widget.phone, "customer", _nameController.text.trim());
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => CustomerHomeScreen(phone: widget.phone),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Register failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSession(String phone, String type, String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("phone", phone);
    await prefs.setString("userType", type);
    await prefs.setBool("name", true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Customer Registration')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Customer Name'),
                validator: (v) => v == null || v.isEmpty ? 'Enter name' : null,
              ),
              const SizedBox(height: 12),

              // Phone + OTP
              Row(
                children: [
                  SizedBox(
                    width: 90,
                    child: TextFormField(
                      controller: _countryController,
                      enabled: false,
                      decoration: const InputDecoration(labelText: '+91'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      initialValue: widget.phone,
                      enabled: false,
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: (_isLoading || _resendSeconds > 0 && _otpSent)
                        ? null
                        : _sendOtp,
                    child: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Send OTP'),
                  ),
                ],
              ),
              if (_otpSent && !_otpVerified) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _otpController,
                  decoration: const InputDecoration(labelText: 'Enter OTP'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: _isLoading ? null : _verifyOtp,
                      child: const Text('Verify OTP'),
                    ),
                    const SizedBox(width: 12),
                    if (_resendSeconds > 0)
                      Text("Resend in $_resendSeconds s")
                    else
                      TextButton(
                        onPressed: _isLoading ? null : _resendOtp,
                        child: const Text('Resend'),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Checkbox(
                    value: _agreed,
                    onChanged: (v) => setState(() => _agreed = v ?? false),
                  ),
                  const Expanded(
                    child: Text('I agree to the Terms & Conditions'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: (!_agreed || _isLoading) ? null : _register,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Register Customer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
