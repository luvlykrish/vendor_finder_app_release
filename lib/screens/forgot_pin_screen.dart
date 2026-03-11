import 'package:flutter/material.dart';
import '../helpers/pin_auth_helper.dart';
import '../helpers/session_helper.dart';
import '../helpers/security_questions_helper.dart';

class ForgotPinScreen extends StatefulWidget {
  const ForgotPinScreen({super.key});

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  final _phoneController = TextEditingController();
  final _securityAnswerController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  bool _isLoading = false;
  bool _showNewPin = false;
  bool _showConfirmPin = false;
  String? _selectedSecurityQuestion;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    _securityAnswerController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _phoneController.clear();
    _securityAnswerController.clear();
    _newPinController.clear();
    _confirmPinController.clear();
    setState(() {
      _showNewPin = false;
      _showConfirmPin = false;
      _selectedSecurityQuestion = null;
      _errorMessage = null;
      _successMessage = null;
    });
  }

  Future<void> _resetPin() async {
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });

    // Validation
    if (_phoneController.text.trim().isEmpty) {
      setState(() => _errorMessage = "Please enter your phone number");
      return;
    }

    if (_selectedSecurityQuestion == null ||
        _selectedSecurityQuestion!.isEmpty) {
      setState(() => _errorMessage = "Please select your security question");
      return;
    }

    if (_securityAnswerController.text.trim().isEmpty) {
      setState(() => _errorMessage = "Please answer the security question");
      return;
    }

    if (_newPinController.text.isEmpty) {
      setState(() => _errorMessage = "Please enter a new PIN");
      return;
    }

    if (_newPinController.text.length != 4 ||
        !RegExp(r'^\d+$').hasMatch(_newPinController.text)) {
      setState(() => _errorMessage = "New PIN must be exactly 4 digits");
      return;
    }

    if (_confirmPinController.text.isEmpty) {
      setState(() => _errorMessage = "Please confirm your new PIN");
      return;
    }

    if (_newPinController.text != _confirmPinController.text) {
      setState(() => _errorMessage = "New PINs do not match");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Use security question to verify identity and reset PIN
      final result = await PinAuthHelper.verifySecurityQuestionAndResetPin(
        phone: _phoneController.text.trim(),
        securityQuestion: _selectedSecurityQuestion!,
        securityAnswer: _securityAnswerController.text.trim(),
        newPin: _newPinController.text,
      );

      if (result != null && result['type'] == 'success') {
        setState(() {
          _successMessage = "PIN changed successfully! Redirecting to login...";
        });

        // Clear session and navigate back to login after 2 seconds
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          await SessionHelper.clearSession();
          if (mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        }
      } else {
        setState(() {
          _errorMessage =
              result?['message'] ?? "Failed to change PIN. Please try again.";
        });
      }
    } catch (e) {
      setState(() => _errorMessage = "Error: ${e.toString()}");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFED8936),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Change PIN",
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              const Text(
                "Verify your identity to change PIN",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 30),

              // Phone Number Field
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: "Enter phone number",
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(Icons.phone, color: Color(0xFFED8936)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.grey,
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFFED8936),
                      width: 2,
                    ),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                style: const TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 20),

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
                items: SecurityQuestionsHelper.securityQuestions.map((
                  question,
                ) {
                  return DropdownMenuItem<String>(
                    value: question,
                    child: Text(question),
                  );
                }).toList(),
                onChanged: !_isLoading
                    ? (value) =>
                          setState(() => _selectedSecurityQuestion = value)
                    : null,
              ),

              const SizedBox(height: 20),

              // Security Answer Field
              TextField(
                controller: _securityAnswerController,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  labelText: "Answer the security question",
                  hintText: "Type your answer",
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(
                    Icons.check_circle_outline,
                    color: Color(0xFFED8936),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.grey,
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFFED8936),
                      width: 2,
                    ),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),

              const SizedBox(height: 20),

              // New PIN Field
              TextField(
                controller: _newPinController,
                keyboardType: TextInputType.number,
                obscureText: !_showNewPin,
                maxLength: 4,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: "Enter new PIN (4 digits)",
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                    color: Color(0xFFED8936),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showNewPin ? Icons.visibility : Icons.visibility_off,
                      color: Colors.grey,
                    ),
                    onPressed: () => setState(() => _showNewPin = !_showNewPin),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.grey,
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFFED8936),
                      width: 2,
                    ),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                  counterText: "",
                ),
                style: const TextStyle(
                  fontSize: 20,
                  letterSpacing: 4,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              // Confirm PIN Field
              TextField(
                controller: _confirmPinController,
                keyboardType: TextInputType.number,
                obscureText: !_showConfirmPin,
                maxLength: 4,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: "Confirm new PIN (4 digits)",
                  hintStyle: const TextStyle(color: Colors.grey),
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                    color: Color(0xFFED8936),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showConfirmPin ? Icons.visibility : Icons.visibility_off,
                      color: Colors.grey,
                    ),
                    onPressed: () =>
                        setState(() => _showConfirmPin = !_showConfirmPin),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.grey,
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFFED8936),
                      width: 2,
                    ),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                  counterText: "",
                ),
                style: const TextStyle(
                  fontSize: 20,
                  letterSpacing: 4,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              // Error Message
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    border: Border.all(color: Colors.red, width: 1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Success Message
              if (_successMessage != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    border: Border.all(color: Colors.green, width: 1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _successMessage!,
                          style: const TextStyle(
                            color: Colors.green,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 30),

              // Reset Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _resetPin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFED8936),
                    disabledBackgroundColor: Colors.grey[400],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "Change PIN",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 15),

              // Clear Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: _isLoading ? null : _resetForm,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                      color: Color(0xFFED8936),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Clear Form",
                    style: TextStyle(
                      color: Color(0xFFED8936),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
