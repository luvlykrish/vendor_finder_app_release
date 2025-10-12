import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionHelper {
  static Future<Map<String, String?>> getSession() async {
    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString("phone");
    final userType = prefs.getString("userType");
    final name = prefs.getString("name");
    debugPrint(
      "SessionHelper.getSession() → phone: $phone, userType: $userType, name: $name",
    );
    return {
      "id": prefs.getString("id"),
      "phone": prefs.getString("phone"),
      "userType": prefs.getString("userType"),
      "name": prefs.getString("name"),
    };
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey('id') && prefs.getString('id')!.isNotEmpty;
  }

  static Future<String?> getUserType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('userType');
  }

  static Future<void> saveSession(
    String id,
    String phone,
    String userType,
    String name,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final existingType = prefs.getString("userType");

    // Only overwrite if userType is different and intentional
    if (existingType != null && existingType != userType) {
      debugPrint(
        "⚠️ Overwriting session userType from $existingType to $userType for $phone",
      );
    }
    await prefs.setString("id", id);
    await prefs.setString("phone", phone);
    await prefs.setString("userType", userType);
    await prefs.setString("name", name);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<void> saveUserDetails(Map<String, dynamic> userDetails) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('id', userDetails['id'] ?? '');
    await prefs.setString('name', userDetails['name'] ?? '');
    await prefs.setString('phone', userDetails['phone'] ?? '');
    await prefs.setString(
      'userType',
      userDetails['userType'] ?? 'customer',
    ); // "vendor" or "customer"
    // Add any other details you want to save
  }

  static Future<Map<String, String>> getUserDetails() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'id': prefs.getString('id') ?? '',
      'name': prefs.getString('name') ?? '',
      'phone': prefs.getString('phone') ?? '',
      'userType': prefs.getString('userType') ?? 'customer',
    };
  }
}
