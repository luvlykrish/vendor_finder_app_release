import 'package:flutter/material.dart';
import 'responsive_helper.dart';

/// Extension on BuildContext for responsive values
extension ResponsiveContext on BuildContext {
  /// Get responsive font size
  double responsiveFontSize(double baseSize) {
    return ResponsiveHelper.responsiveFontSize(baseSize);
  }

  /// Get responsive width percentage
  double responsiveWidth(double percentage) {
    return ResponsiveHelper.responsiveWidth(percentage);
  }

  /// Get responsive height percentage
  double responsiveHeight(double percentage) {
    return ResponsiveHelper.responsiveHeight(percentage);
  }

  /// Get screen type
  ScreenType getScreenType() {
    return ResponsiveHelper.getScreenType();
  }

  /// Get adaptive padding
  EdgeInsets getAdaptivePadding({double? horizontal, double? vertical}) {
    return ResponsiveHelper.getAdaptivePadding(
      horizontal: horizontal,
      vertical: vertical,
    );
  }

  /// Get adaptive border radius
  BorderRadius getAdaptiveBorderRadius({double baseRadius = 12}) {
    return ResponsiveHelper.getAdaptiveBorderRadius(baseRadius: baseRadius);
  }

  /// Get adaptive icon size
  double getAdaptiveIconSize({double baseSize = 24}) {
    return ResponsiveHelper.getAdaptiveIconSize(baseSize: baseSize);
  }

  /// Check if portrait
  bool isPortrait() {
    return ResponsiveHelper.isPortrait();
  }

  /// Check if landscape
  bool isLandscape() {
    return ResponsiveHelper.isLandscape();
  }

  /// Check if phone
  bool isPhone() {
    return ResponsiveHelper.getScreenType() == ScreenType.phone;
  }

  /// Check if tablet
  bool isTablet() {
    return ResponsiveHelper.getScreenType() == ScreenType.tablet;
  }

  /// Check if desktop
  bool isDesktop() {
    return ResponsiveHelper.getScreenType() == ScreenType.desktop;
  }
}

/// Widget for responsive image with proper scaling
class ResponsiveImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;
  final bool isNetworkImage;
  final bool allowMemoryCache;

  const ResponsiveImage(
    this.imageUrl, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.onTap,
    this.isNetworkImage = false,
    this.allowMemoryCache = true,
  });

  @override
  Widget build(BuildContext context) {
    final actualWidth = width ?? MediaQuery.of(context).size.width;
    final actualHeight = height ?? MediaQuery.of(context).size.width * 0.75;

    Widget imageWidget;

    if (isNetworkImage) {
      imageWidget = Image.network(
        imageUrl,
        width: actualWidth,
        height: actualHeight,
        fit: fit,
        cacheHeight: (actualHeight * MediaQuery.of(context).devicePixelRatio)
            .toInt(),
        cacheWidth: (actualWidth * MediaQuery.of(context).devicePixelRatio)
            .toInt(),
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: actualWidth,
            height: actualHeight,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: borderRadius,
            ),
            child: const Icon(Icons.image_not_supported, color: Colors.grey),
          );
        },
      );
    } else {
      imageWidget = Image.asset(
        imageUrl,
        width: actualWidth,
        height: actualHeight,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: actualWidth,
            height: actualHeight,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: borderRadius,
            ),
            child: const Icon(Icons.image_not_supported, color: Colors.grey),
          );
        },
      );
    }

    if (borderRadius != null) {
      imageWidget = ClipRRect(borderRadius: borderRadius!, child: imageWidget);
    }

    if (onTap != null) {
      imageWidget = GestureDetector(onTap: onTap, child: imageWidget);
    }

    return imageWidget;
  }
}

/// Responsive container with adaptive padding and sizing
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final Decoration? decoration;
  final Alignment? alignment;
  final BoxFit? fit;

  const ResponsiveContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.decoration,
    this.alignment,
    this.fit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      padding: padding ?? context.getAdaptivePadding(),
      margin: margin,
      decoration: decoration,
      alignment: alignment,
      child: child,
    );
  }
}

/// Safe responsive text for adaptive font sizing
class ResponsiveText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final double? baseFontSize;

  const ResponsiveText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.baseFontSize,
  });

  @override
  Widget build(BuildContext context) {
    final fontSize = baseFontSize ?? (style?.fontSize ?? 14);
    final responsiveSize = context.responsiveFontSize(fontSize);

    return Text(
      text,
      style: (style ?? const TextStyle()).copyWith(fontSize: responsiveSize),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// Responsive grid view builder
class ResponsiveGridView extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final ScrollPhysics? physics;
  final EdgeInsets? padding;
  final bool shrinkWrap;
  final double mainAxisSpacing;
  final double crossAxisSpacing;

  const ResponsiveGridView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.physics,
    this.padding,
    this.shrinkWrap = false,
    this.mainAxisSpacing = 8,
    this.crossAxisSpacing = 8,
  });

  @override
  Widget build(BuildContext context) {
    final screenType = context.getScreenType();
    final crossAxisCount = screenType == ScreenType.phone
        ? 2
        : screenType == ScreenType.tablet
        ? 3
        : 4;

    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: mainAxisSpacing,
        crossAxisSpacing: crossAxisSpacing,
        childAspectRatio: 1,
      ),
      itemCount: itemCount,
      itemBuilder: itemBuilder,
      physics: physics,
      padding: padding,
      shrinkWrap: shrinkWrap,
    );
  }
}
