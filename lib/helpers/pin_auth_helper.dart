import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'util_helper.dart';

class PinAuthHelper {
  /// Register with PIN and Security Question
  static Future<Map<String, dynamic>?> registerWithPin({
    required String phone,
    required String name,
    required String pin,
    required String deviceId,
    required String userType,
    String? securityQuestion,
    String? securityAnswer,
  }) async {
    final url = Uri.parse("${AppConfig.baseUrl}/api/auth/pin/register");
    final cleanPhone = UtilHelper.cleanPhoneNumber(phone);

    debugPrint(
      "📝 PIN Register Request - Phone: $cleanPhone, UserType: $userType",
    );

    final body = {
      "phone": cleanPhone,
      "name": name,
      "pin": pin,
      "deviceId": deviceId,
      "userType": userType,
    };

    // Add security question if provided
    if (securityQuestion != null && securityAnswer != null) {
      body['securityQuestion'] = securityQuestion;
      body['securityAnswer'] = securityAnswer;
    }

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(body),
    );

    debugPrint("📝 PIN Register Response Status: ${response.statusCode}");
    debugPrint("📝 PIN Register Response Body: ${response.body}");

    try {
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        if (data['type'] == 'success') {
          debugPrint("✅ PIN Registration Successful");
        } else {
          debugPrint("❌ PIN Registration Failed: ${data['message']}");
        }
      } else {
        debugPrint("❌ PIN Registration Failed: ${data['message']}");
      }
      return data;
    } catch (e) {
      debugPrint("❌ PIN Registration Failed to parse response: $e");
      return null;
    }
  }

  /// Login with PIN
  static Future<Map<String, dynamic>?> loginWithPin({
    required String phone,
    required String pin,
  }) async {
    final url = Uri.parse("${AppConfig.baseUrl}/api/auth/pin/login");
    final cleanPhone = UtilHelper.cleanPhoneNumber(phone);

    debugPrint("🔐 PIN Login Request - Phone: $cleanPhone");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"phone": cleanPhone, "pin": pin}),
    );

    debugPrint("🔐 PIN Login Response Status: ${response.statusCode}");
    debugPrint("🔐 PIN Login Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['type'] == 'success') {
        debugPrint("✅ PIN Login Successful");
        return data;
      }
    }

    debugPrint("❌ PIN Login Failed: ${response.body}");
    return null;
  }

  /// Device Login (biometric)
  static Future<Map<String, dynamic>?> deviceLogin({
    required String phone,
    required String deviceId,
  }) async {
    final url = Uri.parse("${AppConfig.baseUrl}/api/auth/pin/device-login");
    final cleanPhone = UtilHelper.cleanPhoneNumber(phone);

    debugPrint("📱 Device Login Request - Phone: $cleanPhone");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"phone": cleanPhone, "deviceId": deviceId}),
    );

    debugPrint("📱 Device Login Response Status: ${response.statusCode}");
    debugPrint("📱 Device Login Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['type'] == 'success') {
        debugPrint("✅ Device Login Successful");
        return data;
      }
    }

    debugPrint("❌ Device Login Failed: ${response.body}");
    return null;
  }

  /// Add new device
  static Future<Map<String, dynamic>?> addDevice({
    required String phone,
    required String pin,
    required String deviceId,
    required String deviceName,
  }) async {
    final url = Uri.parse("${AppConfig.baseUrl}/api/auth/pin/add-device");
    final cleanPhone = UtilHelper.cleanPhoneNumber(phone);

    debugPrint("📱 Add Device Request - Phone: $cleanPhone");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "phone": cleanPhone,
        "pin": pin,
        "deviceId": deviceId,
        "deviceName": deviceName,
      }),
    );

    debugPrint("📱 Add Device Response Status: ${response.statusCode}");
    debugPrint("📱 Add Device Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['type'] == 'success') {
        debugPrint("✅ Device Added Successfully");
        return data;
      }
    }

    debugPrint("❌ Add Device Failed: ${response.body}");
    return null;
  }

  /// Change PIN
  static Future<Map<String, dynamic>?> changePin({
    required String phone,
    required String oldPin,
    required String newPin,
  }) async {
    final url = Uri.parse("${AppConfig.baseUrl}/api/auth/pin/change-pin");
    final cleanPhone = UtilHelper.cleanPhoneNumber(phone);

    debugPrint("🔐 Change PIN Request - Phone: $cleanPhone");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "phone": cleanPhone,
        "oldPin": oldPin,
        "newPin": newPin,
      }),
    );

    debugPrint("🔐 Change PIN Response Status: ${response.statusCode}");
    debugPrint("🔐 Change PIN Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['type'] == 'success') {
        debugPrint("✅ PIN Changed Successfully");
        return data;
      }
    }

    debugPrint("❌ Change PIN Failed: ${response.body}");
    return null;
  }

  /// Get user info
  static Future<Map<String, dynamic>?> getUserInfo({
    required String phone,
    required String pin,
  }) async {
    final url = Uri.parse("${AppConfig.baseUrl}/api/auth/pin/user-info");
    final cleanPhone = UtilHelper.cleanPhoneNumber(phone);

    debugPrint("👤 Get User Info Request - Phone: $cleanPhone");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"phone": cleanPhone, "pin": pin}),
    );

    debugPrint("👤 Get User Info Response Status: ${response.statusCode}");
    debugPrint("👤 Get User Info Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['type'] == 'success') {
        debugPrint("✅ User Info Retrieved");
        return data;
      }
    }

    debugPrint("❌ Get User Info Failed: ${response.body}");
    return null;
  }

  /// Forgot PIN - Reset PIN without old PIN verification
  static Future<Map<String, dynamic>?> forgotPin({
    required String phone,
    required String newPin,
  }) async {
    final url = Uri.parse("${AppConfig.baseUrl}/api/auth/pin/forgot-pin");
    final cleanPhone = UtilHelper.cleanPhoneNumber(phone);

    debugPrint("🔄 Forgot PIN Request - Phone: $cleanPhone");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"phone": cleanPhone, "newPin": newPin}),
    );

    debugPrint("🔄 Forgot PIN Response Status: ${response.statusCode}");
    debugPrint("🔄 Forgot PIN Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['type'] == 'success') {
        debugPrint("✅ PIN Reset Successful");
        return data;
      }
    }

    debugPrint("❌ PIN Reset Failed: ${response.body}");
    return null;
  }

  /// Verify Security Questions and Reset PIN
  static Future<Map<String, dynamic>?> verifySecurityQuestionAndResetPin({
    required String phone,
    required String securityQuestion,
    required String securityAnswer,
    required String newPin,
  }) async {
    final url = Uri.parse(
      "${AppConfig.baseUrl}/api/auth/pin/verify-security-question",
    );
    final cleanPhone = UtilHelper.cleanPhoneNumber(phone);

    debugPrint("🔐 Verify Security Question Request - Phone: $cleanPhone");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "phone": cleanPhone,
        "securityQuestion": securityQuestion,
        "securityAnswer": securityAnswer,
        "newPin": newPin,
      }),
    );

    debugPrint("🔐 Security Question Response Status: ${response.statusCode}");
    debugPrint("🔐 Security Question Response Body: ${response.body}");

    try {
      final data = jsonDecode(response.body);
      debugPrint("🔐 Response parsed: ${data['message']}");
      return data;
    } catch (e) {
      debugPrint("❌ Failed to parse response: $e");
      return null;
    }
  }

  /// Check if user is registered (checks LoginDetails collection)
  static Future<Map<String, dynamic>?> checkRegistration({
    required String phone,
  }) async {
    final url = Uri.parse(
      "${AppConfig.baseUrl}/api/auth/check-registration/$phone",
    );

    debugPrint("🔍 Checking registration for: $phone");

    try {
      final response = await http.get(url);

      debugPrint(
        "🔍 Check Registration Response Status: ${response.statusCode}",
      );
      debugPrint("🔍 Check Registration Response Body: ${response.body}");

      final data = jsonDecode(response.body);
      return data;
    } catch (e) {
      debugPrint("❌ Check Registration Error: $e");
      return null;
    }
  }
}
