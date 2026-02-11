class AppConfig {
  static const String devBaseUrl =
      "http://10.0.2.2:8080"; // For Android emulator (localhost)
  static const String prodBaseUrl =
      "https://vendor-finder.onrender.com"; // Your Render API

  static const bool isProduction = bool.fromEnvironment('dart.vm.product');

  static String get baseUrl => isProduction ? prodBaseUrl : devBaseUrl;
}
