// lib/services/session_helper.dart
import 'package:shared_preferences/shared_preferences.dart';

class SessionHelper {
  static Future<Map<String, String?>> getSession() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      "phone": prefs.getString("phone"),
      "userType": prefs.getString("userType"),
    };
  }

  static Future<void> saveSession(String phone, String userType) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("phone", phone);
    await prefs.setString("userType", userType);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
