import 'package:flutter/foundation.dart';

class AppConfig {
  static const String devBaseUrl =
      "http://10.0.2.2:8080"; // For Android emulator (localhost)
  static const String prodBaseUrl =
      "https://vendor-finder.onrender.com"; // Your Render API

  /// Uses kReleaseMode: true in release builds, false in debug
  static String get baseUrl => kReleaseMode ? prodBaseUrl : devBaseUrl;
}
