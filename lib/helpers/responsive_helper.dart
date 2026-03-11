import 'package:flutter/material.dart';

/// Responsive helper for managing screen sizes and responsive layouts
class ResponsiveHelper {
  static late MediaQueryData _mediaQueryData;
  static late double screenWidth;
  static late double screenHeight;
  static late double blockSizeHorizontal;
  static late double blockSizeVertical;
  static late double safeAreaHorizontal;
  static late double safeAreaVertical;
  static late double safeBlockHorizontal;
  static late double safeBlockVertical;

  static void init(MediaQueryData mediaQueryData) {
    _mediaQueryData = mediaQueryData;
    screenWidth = mediaQueryData.size.width;
    screenHeight = mediaQueryData.size.height;
    blockSizeHorizontal = screenWidth / 100;
    blockSizeVertical = screenHeight / 100;

    safeAreaHorizontal =
        mediaQueryData.padding.left + mediaQueryData.padding.right;
    safeAreaVertical =
        mediaQueryData.padding.top + mediaQueryData.padding.bottom;
    safeBlockHorizontal = (screenWidth - safeAreaHorizontal) / 100;
    safeBlockVertical = (screenHeight - safeAreaVertical) / 100;
  }

  /// Get screen type
  static ScreenType getScreenType() {
    if (screenWidth < 600) {
      return ScreenType.phone;
    } else if (screenWidth < 900) {
      return ScreenType.tablet;
    } else {
      return ScreenType.desktop;
    }
  }

  /// Responsive font size
  static double responsiveFontSize(double baseSize) {
    return baseSize * blockSizeHorizontal;
  }

  /// Responsive width
  static double responsiveWidth(double percentage) {
    return screenWidth * (percentage / 100);
  }

  /// Responsive height
  static double responsiveHeight(double percentage) {
    return screenHeight * (percentage / 100);
  }

  /// Safe responsive width (excludes safe area)
  static double safeResponsiveWidth(double percentage) {
    return safeBlockHorizontal * percentage;
  }

  /// Safe responsive height (excludes safe area)
  static double safeResponsiveHeight(double percentage) {
    return safeBlockVertical * percentage;
  }

  /// Get adaptive padding based on screen size
  static EdgeInsets getAdaptivePadding({
    double? all,
    double? horizontal,
    double? vertical,
  }) {
    final h = horizontal ?? 16.0;
    final v = vertical ?? 8.0;

    if (getScreenType() == ScreenType.phone) {
      return EdgeInsets.symmetric(
        horizontal: h * blockSizeHorizontal,
        vertical: v * blockSizeVertical,
      );
    } else if (getScreenType() == ScreenType.tablet) {
      return EdgeInsets.symmetric(
        horizontal: h * blockSizeHorizontal * 1.2,
        vertical: v * blockSizeVertical * 1.2,
      );
    } else {
      return EdgeInsets.symmetric(
        horizontal: h * blockSizeHorizontal * 1.5,
        vertical: v * blockSizeVertical * 1.5,
      );
    }
  }

  /// Get adaptive border radius
  static BorderRadius getAdaptiveBorderRadius({double baseRadius = 12}) {
    final radius = baseRadius * blockSizeHorizontal;
    return BorderRadius.circular(radius);
  }

  /// Get adaptive icon size
  static double getAdaptiveIconSize({double baseSize = 24}) {
    return baseSize * blockSizeHorizontal;
  }

  /// Check if device is in portrait mode
  static bool isPortrait() {
    return screenHeight > screenWidth;
  }

  /// Check if device is in landscape mode
  static bool isLandscape() {
    return screenWidth > screenHeight;
  }

  /// Get device safe area insets
  static EdgeInsets getSafeAreaInsets() {
    return _mediaQueryData.padding;
  }

  /// Get device view insets (keyboard height, etc)
  static EdgeInsets getViewInsets() {
    return _mediaQueryData.viewInsets;
  }

  /// Responsive image fit based on screen type
  static BoxFit getResponsiveImageFit() {
    return getScreenType() == ScreenType.phone ? BoxFit.cover : BoxFit.contain;
  }
}

enum ScreenType { phone, tablet, desktop }
