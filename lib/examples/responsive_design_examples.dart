// ============================================================================
// RESPONSIVE DESIGN IMPLEMENTATION EXAMPLES
// ============================================================================
//
// This file shows practical examples of how to implement responsive design
// in various screens of the Vendor Finder application.
//
// Copy these patterns to your screens and adapt them to your needs.
//
// ============================================================================

import 'package:flutter/material.dart';
import 'package:lomoven/helpers/responsive_extensions.dart';

// ============================================================================
// EXAMPLE 1: Responsive Profile Card
// ============================================================================
// Use Case: Vendor profile display in VendorProfileScreen
// ============================================================================

class ResponsiveProfileCard extends StatelessWidget {
  final String name;
  final String phone;
  final String category;
  final String? photoUrl;
  final VoidCallback onPhotoTap;

  const ResponsiveProfileCard({
    required this.name,
    required this.phone,
    required this.category,
    this.photoUrl,
    required this.onPhotoTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: context.getAdaptivePadding(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // ✅ Responsive Profile Photo
          GestureDetector(
            onTap: onPhotoTap,
            child: Container(
              width: context.getAdaptiveIconSize(baseSize: 96),
              height: context.getAdaptiveIconSize(baseSize: 96),
              decoration: BoxDecoration(
                color: Colors.orange.shade100,
                shape: BoxShape.circle,
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(
                      Icons.person,
                      size: context.getAdaptiveIconSize(baseSize: 48),
                      color: Colors.orange,
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: EdgeInsets.all(context.responsiveWidth(1.5)),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Icon(
                        Icons.camera_alt,
                        size: context.getAdaptiveIconSize(baseSize: 18),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ✅ Adaptive spacing
          SizedBox(width: context.responsiveWidth(5)),

          // ✅ Responsive text content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ResponsiveText(
                  name,
                  baseFontSize: 18,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: context.responsiveHeight(0.8)),
                ResponsiveText(
                  phone,
                  baseFontSize: 14,
                  style: TextStyle(color: Colors.grey[600]),
                ),
                SizedBox(height: context.responsiveHeight(0.5)),
                ResponsiveText(
                  category,
                  baseFontSize: 12,
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// EXAMPLE 2: Responsive Vendor Card for List/Grid
// ============================================================================
// Use Case: Vendor list items in CustomerHomeScreen, VendorsListScreen
// ============================================================================

class ResponsiveVendorCard extends StatelessWidget {
  final String vendorName;
  final String category;
  final String distance;
  final bool available;
  final VoidCallback onTap;

  const ResponsiveVendorCard({
    required this.vendorName,
    required this.category,
    required this.distance,
    required this.available,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: context.getAdaptiveBorderRadius(baseRadius: 12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ✅ Responsive banner height
            Container(
              height: context.responsiveHeight(20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(context.responsiveWidth(3)),
                  topRight: Radius.circular(context.responsiveWidth(3)),
                ),
              ),
              child: Icon(
                Icons.store,
                size: context.getAdaptiveIconSize(baseSize: 48),
              ),
            ),

            // ✅ Responsive card content padding
            Padding(
              padding: context.getAdaptivePadding(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Vendor name with responsive font
                  ResponsiveText(
                    vendorName,
                    baseFontSize: 16,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  SizedBox(height: context.responsiveHeight(0.5)),

                  // Category with adaptive font
                  ResponsiveText(
                    category,
                    baseFontSize: 12,
                    style: TextStyle(color: Colors.grey[600]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  SizedBox(height: context.responsiveHeight(0.8)),

                  // Status row - responsive sizing
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ResponsiveText(
                        distance,
                        baseFontSize: 12,
                        style: const TextStyle(color: Colors.grey),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.responsiveWidth(2),
                          vertical: context.responsiveHeight(0.3),
                        ),
                        decoration: BoxDecoration(
                          color: available ? Colors.green : Colors.red,
                          borderRadius: BorderRadius.circular(
                            context.responsiveWidth(1),
                          ),
                        ),
                        child: ResponsiveText(
                          available ? 'Available' : 'Closed',
                          baseFontSize: 10,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// EXAMPLE 3: Responsive Form Widget
// ============================================================================
// Use Case: Login, Registration, Details screens
// ============================================================================

class ResponsiveFormField extends StatefulWidget {
  final String label;
  final String hint;
  final TextInputType keyboardType;
  final int maxLines;
  final TextEditingController controller;
  final String? Function(String?)? validator;

  const ResponsiveFormField({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.validator,
  });

  @override
  State<ResponsiveFormField> createState() => _ResponsiveFormFieldState();
}

class _ResponsiveFormFieldState extends State<ResponsiveFormField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: context.getAdaptivePadding(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ✅ Responsive label
          ResponsiveText(
            widget.label,
            baseFontSize: 14,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: context.responsiveHeight(0.5)),

          // ✅ Responsive TextFormField
          Focus(
            onFocusChange: (focus) => setState(() => _focused = focus),
            child: TextFormField(
              controller: widget.controller,
              keyboardType: widget.keyboardType,
              maxLines: widget.maxLines,
              validator: widget.validator,
              decoration: InputDecoration(
                hintText: widget.hint,
                border: OutlineInputBorder(
                  borderRadius: context.getAdaptiveBorderRadius(baseRadius: 8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: context.getAdaptiveBorderRadius(baseRadius: 8),
                  borderSide: const BorderSide(color: Colors.orange, width: 2),
                ),
                contentPadding: context.getAdaptivePadding(
                  horizontal: 12,
                  vertical: 10,
                ),
                // ✅ Responsive font sizing
                hintStyle: TextStyle(fontSize: context.responsiveFontSize(14)),
              ),
              style: TextStyle(fontSize: context.responsiveFontSize(14)),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// EXAMPLE 4: Responsive Button Widget
// ============================================================================
// Use Case: Submit, Login, Register buttons
// ============================================================================

class ResponsiveButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isLoading;
  final double? widthPercentage; // 0-100%, defaults to 90%

  const ResponsiveButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.widthPercentage = 90,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: context.responsiveWidth(widthPercentage ?? 90),
      height: context.responsiveHeight(6),
      margin: context.getAdaptivePadding(horizontal: 16, vertical: 8),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange,
          shape: RoundedRectangleBorder(
            borderRadius: context.getAdaptiveBorderRadius(baseRadius: 10),
          ),
          elevation: 2,
        ),
        child: isLoading
            ? SizedBox(
                width: context.getAdaptiveIconSize(baseSize: 24),
                height: context.getAdaptiveIconSize(baseSize: 24),
                child: const CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : ResponsiveText(
                label,
                baseFontSize: 16,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}

// ============================================================================
// EXAMPLE 5: Responsive Image Container
// ============================================================================
// Use Case: Vendor banner images, product images
// ============================================================================

class ResponsiveBannerImage extends StatelessWidget {
  final String imagePath;
  final bool isNetworkImage;
  final VoidCallback? onTap;
  final FitType fitType;

  const ResponsiveBannerImage({
    required this.imagePath,
    this.isNetworkImage = false,
    this.onTap,
    this.fitType = FitType.cover,
  });

  @override
  Widget build(BuildContext context) {
    final height = context.responsiveHeight(25); // 25% of screen height
    final width = double.infinity;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: context.getAdaptiveBorderRadius(baseRadius: 12),
          color: Colors.grey[300],
        ),
        child: ClipRRect(
          borderRadius: context.getAdaptiveBorderRadius(baseRadius: 12),
          child: Stack(
            children: [
              ResponsiveImage(
                imagePath,
                width: width,
                height: height,
                fit: fitType == FitType.cover ? BoxFit.cover : BoxFit.contain,
                isNetworkImage: isNetworkImage,
              ),
              // ✅ Adaptive overlay
              if (onTap != null)
                Container(
                  color: Colors.black.withOpacity(0.3),
                  child: Center(
                    child: Icon(
                      Icons.zoom_in,
                      size: context.getAdaptiveIconSize(baseSize: 36),
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum FitType { cover, contain }

// ============================================================================
// EXAMPLE 6: Responsive Chip/Badge
// ============================================================================
// Use Case: Status badges, category chips
// ============================================================================

class ResponsiveChip extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final VoidCallback? onTap;

  const ResponsiveChip({
    required this.label,
    this.backgroundColor = Colors.orange,
    this.textColor = Colors.white,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.responsiveWidth(2.5),
          vertical: context.responsiveHeight(0.6),
        ),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(context.responsiveWidth(3)),
        ),
        child: ResponsiveText(
          label,
          baseFontSize: 12,
          style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

// ============================================================================
// EXAMPLE 7: Responsive List Tile
// ============================================================================
// Use Case: Settings, options lists
// ============================================================================

class ResponsiveListTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const ResponsiveListTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: context.getAdaptivePadding(horizontal: 16, vertical: 10),
        margin: EdgeInsets.symmetric(
          vertical: context.responsiveHeight(0.5),
          horizontal: context.responsiveWidth(2),
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: context.getAdaptiveBorderRadius(baseRadius: 10),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Row(
          children: [
            // ✅ Responsive icon
            Icon(
              icon,
              size: context.getAdaptiveIconSize(baseSize: 24),
              color: Colors.orange,
            ),
            SizedBox(width: context.responsiveWidth(3)),

            // Text content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ResponsiveText(
                    title,
                    baseFontSize: 16,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: context.responsiveHeight(0.3)),
                  ResponsiveText(
                    subtitle,
                    baseFontSize: 12,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),

            // Trailing widget
            if (trailing != null) ...[
              SizedBox(width: context.responsiveWidth(2)),
              trailing!,
            ] else
              Icon(
                Icons.arrow_forward_ios,
                size: context.getAdaptiveIconSize(baseSize: 16),
                color: Colors.grey[400],
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// EXAMPLE 8: Responsive Dialog
// ============================================================================
// Use Case: Confirmation dialogs, alerts
// ============================================================================

class ResponsiveAlertDialog extends StatelessWidget {
  final String title;
  final String message;
  final String positiveButtonText;
  final String negativeButtonText;
  final VoidCallback onPositive;
  final VoidCallback onNegative;

  const ResponsiveAlertDialog({
    required this.title,
    required this.message,
    required this.positiveButtonText,
    required this.negativeButtonText,
    required this.onPositive,
    required this.onNegative,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: ResponsiveText(
        title,
        baseFontSize: 18,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: context.responsiveWidth(80),
        child: ResponsiveText(message, baseFontSize: 14),
      ),
      contentPadding: context.getAdaptivePadding(horizontal: 16, vertical: 12),
      actionsPadding: context.getAdaptivePadding(horizontal: 16, vertical: 8),
      actions: [
        TextButton(
          onPressed: onNegative,
          child: ResponsiveText(
            negativeButtonText,
            baseFontSize: 14,
            style: const TextStyle(color: Colors.grey),
          ),
        ),
        ElevatedButton(
          onPressed: onPositive,
          child: ResponsiveText(
            positiveButtonText,
            baseFontSize: 14,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// USAGE EXAMPLES IN SCREENS
// ============================================================================
/*

// In VendorProfileScreen:
@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(title: const Text('Vendor Profile')),
    body: SingleChildScrollView(
      child: Column(
        children: [
          ResponsiveProfileCard(
            name: _vendor.name,
            phone: _vendor.phone,
            category: _vendor.category,
            onPhotoTap: _pickAndUploadPhoto,
          ),
          // ... more widgets
        ],
      ),
    ),
  );  
}

// In CustomerHomeScreen (vendor list):
@override
Widget build(BuildContext context) {
  return ResponsiveGridView(
    itemCount: vendors.length,
    itemBuilder: (context, index) {
      return ResponsiveVendorCard(
        vendorName: vendors[index].name,
        category: vendors[index].category,
        distance: '${distance}km',
        available: vendors[index].available ?? false,
        onTap: () => _showVendorDetails(vendors[index]),
      );
    },
  );
}

// In LoginScreen:
@override
Widget build(BuildContext context) {
  return Scaffold(
    body: SingleChildScrollView(
      child: Column(
        children: [
          ResponsiveFormField(
            label: 'Phone Number',
            hint: 'Enter your phone',
            controller: _phoneController,
            keyboardType: TextInputType.phone,
          ),
          ResponsiveFormField(
            label: 'PIN',
            hint: 'Enter your 4-digit PIN',
            controller: _pinController,
            keyboardType: TextInputType.number,
          ),
          ResponsiveButton(
            label: 'Login',
            onPressed: _login,
            isLoading: _isLoading,
          ),
        ],
      ),
    ),
  );
}

*/
