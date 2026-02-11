import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'util_helper.dart';

class OtpHelper {
  // Send OTP
  static Future<Map<String, dynamic>?> sendOTP(String phone) async {
    final url = Uri.parse("${AppConfig.baseUrl}/api/otp/send");
    final cleanPhone = UtilHelper.cleanPhoneNumber(phone);

    debugPrint("📤 Sending OTP to: $cleanPhone");
    debugPrint("📤 API URL: $url");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"phone": cleanPhone}),
    );

    debugPrint("📥 OTP Send Response Status: ${response.statusCode}");
    debugPrint("📥 OTP Send Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      debugPrint("✅ OTP Sent Successfully");
      debugPrint("✅ Request ID: ${data['request_id']}");
      debugPrint("✅ Type: ${data['type']}");
      return data;
    } else {
      debugPrint("❌ Failed to send OTP: ${response.body}");
      return null;
    }
  }

  // Verify OTP
  static Future<Map<String, dynamic>?> verifyOTP(
    String phone,
    String otp,
    String requestId,
  ) async {
    final cleanPhone = UtilHelper.cleanPhoneNumber(phone);
    final url = Uri.parse("${AppConfig.baseUrl}/api/otp/verify");

    debugPrint("🔐 Verifying OTP");
    debugPrint("🔐 Phone: $cleanPhone");
    debugPrint("🔐 OTP: $otp");
    debugPrint("🔐 Request ID: $requestId");
    debugPrint("🔐 API URL: $url");

    final requestBody = {
      "phone": cleanPhone,
      "otp": otp,
      "request_id": requestId,
    };

    debugPrint("🔐 Request Body: ${jsonEncode(requestBody)}");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(requestBody),
    );

    debugPrint("📥 OTP Verify Response Status: ${response.statusCode}");
    debugPrint("📥 OTP Verify Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      debugPrint("✅ OTP Verification Response: $data");
      debugPrint("✅ Message: ${data['message']}");
      debugPrint("✅ Type: ${data['type']}");
      return data;
    } else {
      debugPrint("❌ Failed to verify OTP: ${response.body}");
      return null;
    }
  }
}
