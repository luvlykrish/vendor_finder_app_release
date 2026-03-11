import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/pin_auth_helper.dart';
import '../helpers/device_helper.dart';
import '../helpers/biometric_helper.dart';
import 'customer_profile_screen.dart';
import 'customer_pin_registration_screen.dart';

class CustomerPinLoginScreen extends StatefulWidget {
  const CustomerPinLoginScreen({super.key});

  @override
  State<CustomerPinLoginScreen> createState() => _CustomerPinLoginScreenState();
}

class _CustomerPinLoginScreenState extends State<CustomerPinLoginScreen> {
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();

  bool _isLoading = false;
  bool _showPin = false;
  String? _deviceId;
  bool _biometricAvailable = false;
  String _savedPhone = '';
  String _savedName = '';

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Get device ID
    try {
      final deviceId = await DeviceHelper.getDeviceId();
      setState(() => _deviceId = deviceId);
    } catch (e) {
      debugPrint("❌ Error getting device ID: $e");
    }

    // Check biometric availability
    final canUseBio = await BiometricHelper.canUseBiometrics();
    setState(() => _biometricAvailable = canUseBio);

    // Load saved credentials
    _loadSavedCredentials();

    // Try device login if phone is saved
    if (_savedPhone.isNotEmpty && _biometricAvailable) {
      _tryDeviceLogin();
    }
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString('customer_phone') ?? '';
    final name = prefs.getString('customer_name') ?? '';

    setState(() {
      _savedPhone = phone;
      _savedName = name;
      if (phone.isNotEmpty) {
        _phoneController.text = phone;
      }
    });
  }

  Future<void> _tryDeviceLogin() async {
    if (_savedPhone.isEmpty || _deviceId == null) return;

    final result = await BiometricHelper.authenticateAndGetType(
      reason: "Unlock Lomoven with your biometric",
    );

    if (result['authenticated'] == true) {
      _performDeviceLogin();
    }
  }

  Future<void> _performDeviceLogin() async {
    setState(() => _isLoading = true);

    try {
      final response = await PinAuthHelper.deviceLogin(
        phone: _savedPhone,
        deviceId: _deviceId!,
      );

      if (response != null && response['type'] == 'success') {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Device login successful!'),
            backgroundColor: Colors.green,
          ),
        );

        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => CustomerProfileScreen(phone: _savedPhone),
          ),
          (route) => false,
        );
      } else {
        _showError(response?['message'] ?? 'Device login failed');
      }
    } catch (e) {
      _showError('Device login error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loginWithPin() async {
    if (_phoneController.text.isEmpty) {
      _showError("Please enter phone number");
      return;
    }

    if (_pinController.text.isEmpty || _pinController.text.length != 4) {
      _showError("PIN must be 4 digits");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await PinAuthHelper.loginWithPin(
        phone: _phoneController.text.trim(),
        pin: _pinController.text.trim(),
      );

      if (response != null && response['type'] == 'success') {
        // Save phone for future device login
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('customer_phone', _phoneController.text.trim());
        await prefs.setBool('customer_logged_in', true);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Login successful!'),
            backgroundColor: Colors.green,
          ),
        );

        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) =>
                CustomerProfileScreen(phone: _phoneController.text.trim()),
          ),
          (route) => false,
        );
      } else {
        _showError(response?['message'] ?? 'Invalid credentials');
      }
    } catch (e) {
      _showError('Login error: $e');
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
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login"), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(Icons.login, size: 48, color: Colors.green),
                  const SizedBox(height: 10),
                  const Text(
                    "Welcome Back!",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _savedName.isNotEmpty
                        ? "Login as $_savedName"
                        : "Login with your PIN",
                    style: const TextStyle(color: Colors.black54, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Biometric Login (if available)
            if (_biometricAvailable && _savedPhone.isNotEmpty)
              Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _tryDeviceLogin,
                    icon: const Icon(Icons.fingerprint),
                    label: const Text("Biometric Login"),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: Colors.purple,
                      disabledBackgroundColor: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  const Text("OR", textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                ],
              ),

            // Phone Number
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              enabled: !_isLoading,
              decoration: InputDecoration(
                labelText: "Phone Number",
                prefixIcon: const Icon(Icons.phone),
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
              enabled: !_isLoading,
              decoration: InputDecoration(
                labelText: "Enter PIN (4 digits)",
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
            const SizedBox(height: 24),

            // Login Button
            ElevatedButton(
              onPressed: _isLoading ? null : _loginWithPin,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.green,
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
                      "LOGIN",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
            const SizedBox(height: 16),

            // Divider
            const Divider(),
            const SizedBox(height: 16),

            // Register Link
            Column(
              children: [
                const Text(
                  "Don't have an account?",
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CustomerPinRegistrationScreen(),
                      ),
                    );
                  },
                  child: const Text("Create Account"),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Info Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                border: Border.all(color: Colors.blue),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
