import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';

class WhatsAppHelper {
  /// Launch WhatsApp with pre-filled message
  static Future<void> launchOrderChat(
    BuildContext context, {
    required String phone,
    required String vendorName,
    required String orderId,
    required String customerName,
  }) async {
    // Normalize phone for wa.me link
    final normalized = phone.startsWith('91') || phone.startsWith('+91')
        ? phone.replaceAll('+', '')
        : '91$phone';

    // Pre-filled WhatsApp message
    final message =
        """
Hello $vendorName ,
I’d like to order.

🆔 Order Ref: $orderId
👤 Customer: $customerName

(Order placed via Lomoven)
""";

    final encodedMessage = Uri.encodeComponent(message);
    final Uri chatUrl = Uri.parse(
      "https://wa.me/$normalized?text=$encodedMessage",
    );

    if (!await launchUrl(chatUrl, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("WhatsApp not installed or link not supported"),
        ),
      );
    }
  }

  // This class can be expanded in the future if needed
  static Future<void> launchWhatsApp(
    BuildContext context,
    String phone,
    String businessName,
  ) async {
    final normalized = phone.startsWith('91') || phone.startsWith('+91')
        ? phone.replaceAll('+', '')
        : '91$phone';
    final encodedMessage = Uri.encodeComponent(
      "Hi $businessName, I would like to see your catalogue",
    );

    final Uri chatUrl = Uri.parse(
      "https://wa.me/$normalized?text=$encodedMessage",
    );

    if (!await launchUrl(chatUrl, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("WhatsApp not installed or link not supported"),
        ),
      );
    } else {
      await launchUrl(chatUrl, mode: LaunchMode.externalApplication);
    }
  }

  static Future<void> launchCatalog(
    BuildContext context,
    String phone,
    String businessName,
  ) async {
    final normalized = phone.startsWith('91') || phone.startsWith('+91')
        ? phone.replaceAll('+', '')
        : '91$phone';
    final Uri catalogUrl = Uri.parse("https://wa.me/c/$normalized");
    final Uri chatUrl = Uri.parse(
      "https://wa.me/$normalized?text=Hi%20$businessName",
    );
    if (!await launchUrl(catalogUrl, mode: LaunchMode.externalApplication)) {
      if (!await launchUrl(chatUrl, mode: LaunchMode.externalApplication)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("WhatsApp not installed or link not supported"),
          ),
        );
      } else {
        await launchUrl(chatUrl, mode: LaunchMode.externalApplication);
      }
    } else {
      await launchUrl(catalogUrl, mode: LaunchMode.externalApplication);
    }
  }
}
