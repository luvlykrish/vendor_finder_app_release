import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class OtpHelper {
  // Send OTP
  static Future<Map<String, dynamic>?> sendOTP(String phone) async {
    final url = Uri.parse("${AppConfig.baseUrl}/api/otp/send");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"phone": phone}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      debugPrint("✅ OTP Sent: $data");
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
  ) async {
    final url = Uri.parse("${AppConfig.baseUrl}/api/otp/verify");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"phone": phone, "otp": otp}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      debugPrint("✅ OTP Verified: $data");
      return data;
    } else {
      debugPrint("❌ Failed to verify OTP: ${response.body}");
      return null;
    }
  }
}
