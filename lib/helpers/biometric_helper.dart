import 'package:local_auth/local_auth.dart';
import 'package:flutter/material.dart';

class BiometricHelper {
  static final LocalAuthentication _auth = LocalAuthentication();

  /// Check if device supports biometrics
  static Future<bool> canUseBiometrics() async {
    try {
      final isDeviceSupported = await _auth.canCheckBiometrics;
      final availableBiometrics = await _auth.getAvailableBiometrics();
      return isDeviceSupported && availableBiometrics.isNotEmpty;
    } catch (e) {
      debugPrint("Biometric check failed: $e");
      return false;
    }
  }

  /// Get available biometric types
  static Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (e) {
      debugPrint("Error getting biometrics: $e");
      return [];
    }
  }

  /// Authenticate with biometric
  static Future<bool> authenticateWithBiometric({
    required String reason,
  }) async {
    try {
      final isAuthenticated = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
      return isAuthenticated;
    } catch (e) {
      debugPrint("Biometric authentication failed: $e");
      return false;
    }
  }

  /// Check if fingerprint is available
  static Future<bool> isFingerprintAvailable() async {
    try {
      final biometrics = await getAvailableBiometrics();
      return biometrics.contains(BiometricType.fingerprint);
    } catch (e) {
      return false;
    }
  }

  /// Check if face recognition is available
  static Future<bool> isFaceAvailable() async {
    try {
      final biometrics = await getAvailableBiometrics();
      return biometrics.contains(BiometricType.face);
    } catch (e) {
      return false;
    }
  }

  /// Authenticate and get result with type
  static Future<Map<String, dynamic>> authenticateAndGetType({
    required String reason,
  }) async {
    try {
      final biometrics = await getAvailableBiometrics();
      String biometricType = "unknown";

      if (biometrics.contains(BiometricType.face)) {
        biometricType = "face";
      } else if (biometrics.contains(BiometricType.fingerprint)) {
        biometricType = "fingerprint";
      } else if (biometrics.contains(BiometricType.iris)) {
        biometricType = "iris";
      }

      final isAuthenticated = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      return {"authenticated": isAuthenticated, "type": biometricType};
    } catch (e) {
      debugPrint("Biometric authentication error: $e");
      return {"authenticated": false, "type": "error", "error": e.toString()};
    }
  }
}
