import 'dart:async';
import 'package:flutter/material.dart';
import '../models/vendor.dart';
import '../models/category.dart';
import '../services/vendor_api.dart';
import 'map_picker_screen.dart';
import 'vendor_profile_screen.dart';
import '../helpers/otp_helper.dart'; // <-- Msg91 helper
import 'package:shared_preferences/shared_preferences.dart';

class VendorRegistrationScreen extends StatefulWidget {
  final String phone;
  const VendorRegistrationScreen({super.key, required this.phone});

  @override
  State<VendorRegistrationScreen> createState() =>
      _VendorRegistrationScreenState();
}

class _VendorRegistrationScreenState extends State<VendorRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _businessController = TextEditingController();
  final _categoryController = TextEditingController();
  TextEditingController? _categoryFieldController;
  final _otpController = TextEditingController();
  bool _homeDelivery = false;

  bool _isLoading = false;
  bool _agreed = false;
  double? _latitude;
  double? _longitude;

  // ---- OTP state ----
  bool _otpSent = false;
  bool _otpVerified = false;
  int _resendSeconds = 0;
  Timer? _timer;
  String _reqId = "";

  // Instantiate your helper (replace with real credentials)
  final OtpHelper _otpHelper = OtpHelper(
    widgetId: '356974736a7a343432393638',
    tokenAuth: '470043T6QhcxFaleC68cefca5P1',
  );

  final categories = Category.predefined();

  @override
  void dispose() {
    _nameController.dispose();
    _businessController.dispose();
    _categoryController.dispose();
    _categoryFieldController?.dispose();
    _otpController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  // ----------------- OTP Methods (Msg91) -----------------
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
      _showError('OTP send error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.isEmpty) {
      _showError('Enter OTP');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final response = await _otpHelper.verifyOTP(
        reqId: _reqId,
        otp: _otpController.text.trim(),
        context: context,
      );
      if (response != null && response['type'] == 'success') {
        setState(() => _otpVerified = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('OTP verified'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        _showError('Invalid or expired OTP');
      }
    } catch (e) {
      _showError('OTP verification failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
        setState(() {});
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  // ----------------- Registration -----------------
  Future<void> _register() async {
    if (!_otpVerified) {
      _showError('Please verify OTP first');
      return;
    }

    if (!_formKey.currentState!.validate() ||
        _latitude == null ||
        _longitude == null) {
      _showError('Please fill all fields and pick location');
      return;
    }

    setState(() => _isLoading = true);

    final categoryText =
        _categoryFieldController?.text.trim().isNotEmpty == true
        ? _categoryFieldController!.text
        : _categoryController.text;

    final vendor = Vendor(
      name: _nameController.text.trim(),
      businessName: _businessController.text.trim(),
      category: categoryText.trim(),
      phone: widget.phone,
      latitude: _latitude,
      longitude: _longitude,
      available: true,
      vendorType: 'vendor',
      homeDelivery: _homeDelivery,
    );

    try {
      final created = await registerVendor(vendor);
      await _saveSession(widget.phone, "vendor", _nameController.text.trim());
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => VendorProfileScreen(vendor: created)),
      );
    } catch (e) {
      _showError('Register failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickLocation() async {
    final Map<String, double>? result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MapPickerScreen()),
    );

    if (result != null) {
      setState(() {
        _latitude = result["latitude"];
        _longitude = result["longitude"];
      });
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
      appBar: AppBar(title: const Text('Vendor Registration')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Vendor Name'),
                validator: (v) => v == null || v.isEmpty ? 'Enter name' : null,
              ),
              const SizedBox(height: 12),

              // Phone + OTP
              Row(
                children: [
                  SizedBox(
                    width: 90,
                    child: TextFormField(
                      controller: TextEditingController(text: '+91'),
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
              TextFormField(
                controller: _businessController,
                decoration: const InputDecoration(labelText: 'Business Name'),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter business name' : null,
              ),
              const SizedBox(height: 12),
              Autocomplete<Category>(
                optionsBuilder: (textEditingValue) {
                  final query = textEditingValue.text.toLowerCase();
                  if (query.isEmpty) return categories;
                  return categories.where(
                    (c) => c.name.toLowerCase().contains(query),
                  );
                },
                displayStringForOption: (Category option) => option.name,
                fieldViewBuilder:
                    (context, textController, focusNode, onFieldSubmitted) {
                      _categoryFieldController = textController;

                      // Pre-fill if a category is already selected
                      if (_categoryController.text.isNotEmpty &&
                          textController.text.isEmpty) {
                        textController.text = _categoryController.text;
                      }

                      return TextFormField(
                        controller: textController,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Enter category' : null,
                      );
                    },
                onSelected: (Category selection) {
                  _categoryController.text = selection.name;
                  _categoryFieldController?.text = selection.name;
                },
              ),

              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _isLoading ? null : _pickLocation,
                child: Text(
                  (_latitude == null || _longitude == null)
                      ? 'Pick Location'
                      : 'Location: $_latitude, $_longitude',
                ),
              ),
              const SizedBox(height: 12),
              // ✅ NEW Home Delivery checkbox
              Row(
                children: [
                  Checkbox(
                    value: _homeDelivery,
                    onChanged: (v) =>
                        setState(() => _homeDelivery = v ?? false),
                  ),
                  const Expanded(child: Text('Home Delivery Available')),
                ],
              ),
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
                    : const Text('Register Vendor'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
