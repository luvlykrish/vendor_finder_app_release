import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lomoven/helpers/session_helper.dart';
import '../models/vendor.dart';
import '../models/category.dart';
import '../services/vendor_api.dart';
import 'map_picker_screen.dart';
import 'vendor_profile_screen.dart';
import '../helpers/pin_auth_helper.dart';
import '../helpers/device_helper.dart';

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
  final _phoneController = TextEditingController();
  final _businessController = TextEditingController();
  final _categoryController = TextEditingController();
  TextEditingController? _categoryFieldController;
  final _pinController = TextEditingController();
  final _securityAnswerController = TextEditingController();
  bool _homeDelivery = false;

  bool _isLoading = false;
  bool _agreed = false;
  double? _latitude;
  double? _longitude;
  bool _showPin = false;

  // ---- Security Question state ----
  String? _selectedSecurityQuestion;

  final categories = Category.registrationCategories();

  @override
  void initState() {
    super.initState();
    _phoneController.text = widget.phone;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _businessController.dispose();
    _categoryController.dispose();
    _categoryFieldController?.dispose();
    _pinController.dispose();
    _securityAnswerController.dispose();
    super.dispose();
  }

  // --------- PIN Methods ---------

  void _showError(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  // ✅ Register vendor with PIN and security question
  Future<void> _register() async {
    // ✅ Validate all form fields
    if (!_formKey.currentState!.validate()) {
      _showError('Please fill all fields properly');
      return;
    }

    // ✅ Validate PIN
    if (_pinController.text.isEmpty) {
      _showError('Enter PIN');
      return;
    }
    if (_pinController.text.length != 4) {
      _showError('PIN must be 4 digits');
      return;
    }

    // ✅ Validate security question
    if (_selectedSecurityQuestion == null ||
        _selectedSecurityQuestion!.isEmpty) {
      _showError('Select a security question');
      return;
    }

    // ✅ Validate security answer
    if (_securityAnswerController.text.trim().isEmpty) {
      _showError('Enter security answer');
      return;
    }

    // ✅ Validate location
    if (_latitude == null || _longitude == null) {
      _showError('Please pick a location');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final phone = _phoneController.text.trim();
      final deviceId = await DeviceHelper.getDeviceId();

      // ✅ Step 1: Register PIN and security details in LoginDetails
      final pinResponse = await PinAuthHelper.registerWithPin(
        phone: phone,
        name: _nameController.text.trim(),
        pin: _pinController.text,
        deviceId: deviceId,
        userType: 'vendor',
        securityQuestion: _selectedSecurityQuestion,
        securityAnswer: _securityAnswerController.text.trim(),
      );

      if (pinResponse == null || pinResponse['type'] != 'success') {
        final errorMsg = pinResponse?['message'] ?? 'Failed to register PIN';
        _showError(errorMsg);
        setState(() => _isLoading = false);
        return;
      }

      // ✅ Step 2: Register vendor profile
      final categoryText =
          _categoryFieldController?.text.trim().isNotEmpty == true
          ? _categoryFieldController!.text
          : _categoryController.text;

      final vendor = Vendor(
        name: _nameController.text.trim(),
        businessName: _businessController.text.trim(),
        category: categoryText.trim(),
        phone: phone,
        latitude: _latitude,
        longitude: _longitude,
        available: true,
        vendorType: 'vendor',
        homeDelivery: _homeDelivery,
      );

      final created = await registerVendor(vendor);
      final vendorX = await getVendorByPhone(phone);
      await SessionHelper.saveSession(
        vendorX.id ?? '',
        vendorX.phone,
        "vendor",
        vendorX.name,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration successful!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => VendorProfileScreen(vendor: created)),
      );
    } catch (e) {
      _showError('Registration failed: $e');
      debugPrint('Registration Error: $e');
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

              // Phone Number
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
                      controller: _phoneController,
                      enabled: widget.phone.isEmpty,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      decoration: InputDecoration(labelText: 'Mobile Number'),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Enter phone number';
                        if (v.length != 10) return 'Phone must be 10 digits';
                        if (!RegExp(r'^\d+$').hasMatch(v)) {
                          return 'Only digits allowed';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              // PIN Input - Always visible
              const SizedBox(height: 12),
              TextFormField(
                controller: _pinController,
                decoration: InputDecoration(
                  labelText: 'Enter PIN (4 digits)',
                  prefixIcon: const Icon(Icons.lock, color: Color(0xFFED8936)),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showPin ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() => _showPin = !_showPin);
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                keyboardType: TextInputType.number,
                obscureText: !_showPin,
                maxLength: 4,
              ),
              // Security Question - Always shown (before and after PIN set)
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedSecurityQuestion,
                hint: const Text('Select a security question'),
                isExpanded: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.help_outline,
                    color: Color(0xFFED8936),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                items:
                    [
                      'What is your mother\'s maiden name?',
                      'What was the name of your first pet?',
                      'In what city were you born?',
                      'What is your favorite book?',
                      'What is the name of your elementary school?',
                      'What is your favorite color?',
                      'What was the make of your first car?',
                      'What is your favorite movie?',
                      'What is your favorite sport?',
                      'What is your favorite food?',
                    ].map((question) {
                      return DropdownMenuItem<String>(
                        value: question,
                        child: Text(question, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                onChanged: (value) {
                  setState(() => _selectedSecurityQuestion = value);
                },
                validator: (value) =>
                    value == null ? 'Select a security question' : null,
              ),
              const SizedBox(height: 12),
              // Security Answer - Always shown
              TextFormField(
                controller: _securityAnswerController,
                decoration: InputDecoration(
                  labelText: 'Answer to security question',
                  prefixIcon: const Icon(
                    Icons.vpn_key,
                    color: Color(0xFFED8936),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter your answer' : null,
              ),

              const SizedBox(height: 12),
              TextFormField(
                controller: _businessController,
                decoration: const InputDecoration(labelText: 'Business Name'),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter business name' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Category>(
                decoration: const InputDecoration(
                  labelText: 'Category',
                  hintText: 'Select your business category',
                ),
                items: categories
                    .map(
                      (cat) => DropdownMenuItem<Category>(
                        value: cat,
                        child: Text(cat.name),
                      ),
                    )
                    .toList(),
                onChanged: (Category? newCategory) {
                  if (newCategory != null) {
                    _categoryController.text = newCategory.name;
                    if (_categoryFieldController != null) {
                      _categoryFieldController!.text = newCategory.name;
                    }
                  }
                },
                validator: (value) =>
                    value == null ? 'Please select a category' : null,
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
