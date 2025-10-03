import 'package:shared_preferences/shared_preferences.dart';

class SessionHelper {
  static Future<Map<String, String?>> getSession() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      "id": prefs.getString("id"),
      "phone": prefs.getString("phone"),
      "userType": prefs.getString("userType"),
      "name": prefs.getString("name"),
    };
  }

  static Future<void> saveSession(
    String id,
    String phone,
    String userType,
    String name,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("id", id);
    await prefs.setString("phone", phone);
    await prefs.setString("userType", userType);
    await prefs.setString("name", name);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
