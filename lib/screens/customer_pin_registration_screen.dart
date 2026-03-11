import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/pin_auth_helper.dart';
import '../helpers/device_helper.dart';
import 'customer_home_screen.dart';

class CustomerPinRegistrationScreen extends StatefulWidget {
  const CustomerPinRegistrationScreen({super.key});

  @override
  State<CustomerPinRegistrationScreen> createState() =>
      _CustomerPinRegistrationScreenState();
}

class _CustomerPinRegistrationScreenState
    extends State<CustomerPinRegistrationScreen> {
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  final _securityAnswerController = TextEditingController();

  bool _isLoading = false;
  bool _showPin = false;
  bool _showConfirmPin = false;
  String? _deviceId;
  String? _selectedSecurityQuestion;

  @override
  void initState() {
    super.initState();
    _getDeviceId();
  }

  Future<void> _getDeviceId() async {
    try {
      final deviceId = await DeviceHelper.getDeviceId();
      final deviceName = await DeviceHelper.getDeviceName();
      setState(() {
        _deviceId = deviceId;
      });
      debugPrint("📱 Device ID: $deviceId");
      debugPrint("📱 Device Name: $deviceName");
    } catch (e) {
      debugPrint("❌ Error getting device ID: $e");
    }
  }

  Future<void> _register() async {
    // Validation
    if (_phoneController.text.isEmpty) {
      _showError("Please enter phone number");
      return;
    }

    if (_nameController.text.isEmpty) {
      _showError("Please enter your name");
      return;
    }

    if (_pinController.text.isEmpty || _pinController.text.length != 4) {
      _showError("PIN must be 4 digits");
      return;
    }

    if (_pinController.text != _confirmPinController.text) {
      _showError("PINs do not match");
      return;
    }

    if (_selectedSecurityQuestion == null ||
        _selectedSecurityQuestion!.isEmpty) {
      _showError("Please select a security question");
      return;
    }

    if (_securityAnswerController.text.isEmpty) {
      _showError("Please answer the security question");
      return;
    }

    if (!RegExp(r'^\d{4}$').hasMatch(_pinController.text)) {
      _showError("PIN must contain only numbers");
      return;
    }

    if (_deviceId == null) {
      _showError("Unable to get device ID");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await PinAuthHelper.registerWithPin(
        phone: _phoneController.text.trim(),
        name: _nameController.text.trim(),
        pin: _pinController.text.trim(),
        deviceId: _deviceId!,
        userType: 'customer',
        securityQuestion: _selectedSecurityQuestion,
        securityAnswer: _securityAnswerController.text.trim(),
      );

      if (response != null && response['type'] == 'success') {
        // Save to local storage
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('customer_phone', _phoneController.text.trim());
        await prefs.setString('customer_name', _nameController.text.trim());
        await prefs.setString('customer_device_id', _deviceId!);
        await prefs.setBool('customer_registered', true);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Registration successful!'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate to home after 1 second
        await Future.delayed(const Duration(seconds: 1));
        if (!mounted) return;

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) =>
                CustomerHomeScreen(phone: _phoneController.text.trim()),
          ),
          (route) => false,
        );
      } else {
        _showError(response?['message'] ?? 'Registration failed');
      }
    } catch (e) {
      _showError('Registration error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _nameController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    _securityAnswerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Registration"), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(height: 24),

            // Phone Number
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: "Phone Number",
                prefixIcon: const Icon(Icons.phone),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Name
            TextField(
              controller: _nameController,
              keyboardType: TextInputType.name,
              decoration: InputDecoration(
                labelText: "Full Name",
                prefixIcon: const Icon(Icons.person),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // PIN
            TextField(
              controller: _pinController,
              obscureText: !_showPin,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: InputDecoration(
                labelText: "Create PIN (4 digits)",
                hintText: "0000",
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(
                    _showPin ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() => _showPin = !_showPin);
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Confirm PIN
            TextField(
              controller: _confirmPinController,
              obscureText: !_showConfirmPin,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: InputDecoration(
                labelText: "Confirm PIN",
                hintText: "0000",
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(
                    _showConfirmPin ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() => _showConfirmPin = !_showConfirmPin);
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Security Question Dropdown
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
            const SizedBox(height: 16),

            // Security Answer Input
            TextField(
              controller: _securityAnswerController,
              decoration: InputDecoration(
                labelText: "Answer to security question",
                prefixIcon: const Icon(Icons.vpn_key, color: Color(0xFFED8936)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
            const SizedBox(height: 24),

            // Info Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                border: Border.all(color: Colors.amber),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info, color: Colors.amber),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "PIN is 4 digits. Use it for login. Remember it securely!",
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Register Button
            ElevatedButton(
              onPressed: _isLoading ? null : _register,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
                disabledBackgroundColor: Colors.grey,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : const Text(
                      "REGISTER",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
