import 'package:device_info_plus/device_info_plus.dart';

class DeviceHelper {
  static final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  /// Get unique device ID
  static Future<String> getDeviceId() async {
    try {
      final androidInfo = await _deviceInfo.androidInfo;
      final deviceId = androidInfo.id; // Unique device ID
      return deviceId;
    } catch (e) {
      return "unknown-device-${DateTime.now().millisecondsSinceEpoch}";
    }
  }

  /// Get device name
  static Future<String> getDeviceName() async {
    try {
      final androidInfo = await _deviceInfo.androidInfo;
      return androidInfo.model ?? "Unknown Device";
    } catch (e) {
      return "Unknown Device";
    }
  }

  /// Get device OS version
  static Future<String> getDeviceVersion() async {
    try {
      final androidInfo = await _deviceInfo.androidInfo;
      return androidInfo.version.release;
    } catch (e) {
      return "Unknown";
    }
  }

  /// Get full device info
  static Future<Map<String, String>> getFullDeviceInfo() async {
    try {
      final androidInfo = await _deviceInfo.androidInfo;
      return {
        "id": androidInfo.id,
        "model": androidInfo.model ?? "Unknown",
        "brand": androidInfo.brand ?? "Unknown",
        "version": androidInfo.version.release,
        "manufacturer": androidInfo.manufacturer ?? "Unknown",
      };
    } catch (e) {
      return {"error": e.toString()};
    }
  }
}
