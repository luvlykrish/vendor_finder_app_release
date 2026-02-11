import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lomoven/models/order.dart';
import 'package:lomoven/services/order_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../helpers/whatsapp_helper.dart';

class UtilHelper {
  // This class can be expanded in the future if needed

  static Future<void> ensureNotificationPermission() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  }

  static String cleanPhoneNumber(String phone) {
    // Remove '91' or '+91' prefix if present
    String cleanPhone = phone;
    if (cleanPhone.startsWith('+91')) {
      cleanPhone = cleanPhone.substring(3);
    } else if (cleanPhone.startsWith('91') && cleanPhone.length > 10) {
      cleanPhone = cleanPhone.substring(2);
    }
    return cleanPhone;
  }

  static Future<void> openMap(BuildContext context, lat, double lng) async {
    final Uri googleMapsAppUri = Uri.parse('geo:$lat,$lng?q=$lat,$lng');
    final Uri googleMapsWebUri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );

    try {
      // Try to open in Google Maps app first
      if (await canLaunchUrl(googleMapsAppUri)) {
        await launchUrl(googleMapsAppUri);
      }
      // Fallback to browser
      else if (await canLaunchUrl(googleMapsWebUri)) {
        await launchUrl(googleMapsWebUri, mode: LaunchMode.externalApplication);
      }
      // If neither works
      else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not open Google Maps")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error launching map: $e")));
    }
  }

  static Future<void> startLocationService() async {
    // 1. Ask for notification permission first
    await ensureNotificationPermission();

    // 2. Ask for location permission if not already granted
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
  }

  /// ✅ Utility function to calculate Haversine distance in KM
  static double haversineDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const R = 6371; // Earth radius in KM
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a =
        (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            (sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  static double _toRadians(double degree) => degree * (3.141592653589793 / 180);

  /// ✅ Get current location with permission
  static Future<Position?> getCurrentLocation(BuildContext context) async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location services are disabled')),
      );
      return null;
    }

    // Check permission
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied')),
        );
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location permission permanently denied')),
      );
      return null;
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  static Future<void> showOnboardingPopup(
    String userType,
    BuildContext context,
  ) async {
    await showDialog(
      context: context,
      barrierDismissible: false, // Can't dismiss by tapping outside
      barrierColor: Colors.black.withOpacity(
        0.5,
      ), // Dark semi-transparent backdrop
      builder: (BuildContext context) {
        return Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9), // 90% white glass effect
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Title
                Text(
                  userType == "vendor"
                      ? "Welcome Vendor 👨‍🍳"
                      : "Welcome Customer 🛒",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                // Points
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children:
                      (userType == "vendor"
                              ? [
                                  "✔ Manage your shop easily",
                                  "✔ Check-in & Check-out for availability",
                                  "✔ Track customer orders",
                                ]
                              : [
                                  "✔ Find vendors near you",
                                  "✔ Explore categories easily",
                                  "✔ Place orders quickly",
                                ])
                          .map(
                            (point) => Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 6.0,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      point,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                ),

                const SizedBox(height: 20),

                // Got it Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop(true);
                    },
                    child: const Text(
                      "Got it",
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static List<Widget> buildContactButtons(
    BuildContext context,
    Map<String, dynamic> vendor,
  ) {
    final List<Widget> buttons = [];
    final preference = (vendor["orderPreference"] ?? "any")
        .toString()
        .toLowerCase();

    void callVendor() async {
      final Uri uri = Uri(scheme: 'tel', path: vendor["phone"]);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Unable to start call")));
      }
    }

    Widget callBtn = Expanded(
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueAccent,
          minimumSize: const Size.fromHeight(40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(Icons.call),
        label: const Text("Call"),
        onPressed: callVendor,
      ),
    );

    Widget ordNow = Expanded(
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          minimumSize: const Size.fromHeight(40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(Icons.chat),
        label: const Text("Order"),
        onPressed: () => handleOrderNow(context, vendor),
      ),
    );

    Widget msgNow = Expanded(
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange,
          minimumSize: const Size.fromHeight(40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(Icons.menu_book),
        label: const Text("Menu"),
        onPressed: () async {
          final vendorName =
              vendor["name"] ?? vendor["businessName"] ?? "this vendor";

          final proceed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text("View $vendorName’s Catalog"),
              content: Text(
                "You’re about to open $vendorName’s WhatsApp catalog. "
                "Would you like to proceed to view their menu?",
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text("Proceed"),
                ),
              ],
            ),
          );

          if (proceed != true) return;

          try {
            await WhatsAppHelper.launchCatalog(
              context,
              vendor["phone"] ?? "",
              vendorName,
            );
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to open WhatsApp: $e')),
            );
          }
        },
      ),
    );

    switch (preference) {
      case "Call":
        buttons.add(callBtn);
        break;
      case "whatsapp":
        buttons.addAll([
          const SizedBox(width: 12),
          ordNow,
          const SizedBox(width: 12),
          msgNow,
        ]);
        break;
      case "any":
        buttons.addAll([
          callBtn,
          const SizedBox(width: 12),
          ordNow,
          const SizedBox(width: 12),
          msgNow,
        ]);
        break;
      default:
        buttons.addAll([
          callBtn,
          const SizedBox(width: 12),
          ordNow,
          const SizedBox(width: 12),
          msgNow,
        ]);
    }

    return buttons;
  }
}

Future<void> handleOrderNow(
  BuildContext context,
  Map<String, dynamic> vendor,
) async {
  final prefs = await SharedPreferences.getInstance();
  final vendorPhone = vendor["phone"] ?? "";
  final customerPhone = prefs.getString('phone') ?? "";
  final orderId = OrderService.generateOrderId();
  if (customerPhone.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Please login first to place an order")),
    );
    return;
  }

  // 1. Generate order ref (not saved yet)
  final order = Order(
    id: orderId, // depending on schema
    customerPhone: customerPhone,
    vendorPhone: vendorPhone,
    createdAt: DateTime.now(),
    status: "pending",
  );

  // 2. Show confirmation dialog
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text("Confirm Order"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Vendor: ${vendor["businessName"] ?? vendor["name"] ?? ""}"),
          Text("Vendor Phone: $vendorPhone"),
          const SizedBox(height: 8),
          Text(
            "Order Ref: #$orderId",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text("Confirm"),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  try {
    // 3. Save order
    final savedOrder = await OrderService.createOrder(order);

    // 4. Open WhatsApp chat
    await WhatsAppHelper.launchOrderChat(
      context,
      phone: vendor["phone"] ?? "",
      vendorName: vendor["businessName"] ?? vendor["name"] ?? "",
      orderId: savedOrder.id ?? "",
      customerName: prefs.getString('name') ?? "",
    );
  } catch (e) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Failed to create order: $e")));
  }
}
