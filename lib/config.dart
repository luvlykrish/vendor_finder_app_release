class AppConfig {
  static const String devBaseUrl =
      "https://vendor-finder.onrender.com"; // For Android emulator (localhost)
  static const String prodBaseUrl =
      "https://vendor-finder.onrender.com"; // Your Render API

  static const bool isProduction = bool.fromEnvironment('dart.vm.product');

  static String get baseUrl => isProduction ? prodBaseUrl : devBaseUrl;
}
