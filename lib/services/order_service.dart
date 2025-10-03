import 'dart:math';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/order.dart';

const String backendBase =
    'https://mac-draughtier-nonmyopically.ngrok-free.app';

class OrderService {
  /// Generate unique Lomoven order ID
  static String generateOrderId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = Random().nextInt(9999).toString().padLeft(4, '0');
    return "ORD$timestamp$random"; // e.g. LM16963528990004567
  }

  // ---------- CREATE Order ----------
  static Future<Order> createOrder(Order order) async {
    final uri = Uri.parse('$backendBase/api/orders');
    final res = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: json.encode(order.toJson()),
        )
        .timeout(const Duration(seconds: 30));

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Failed to create order: ${res.statusCode}');
    }

    if (res.body.trim().isEmpty) {
      // Fallback: just return the same order (no DB id yet)
      return order;
    }

    final parsed = await _parseJson(res.body);
    if (parsed is Map<String, dynamic>) {
      return Order.fromJson(parsed);
    }
    return order;
  }

  // ---------- Utility to decode JSON off main thread ----------
  static Future<dynamic> _parseJson(String body) async {
    return compute(jsonDecode, body); // runs in background isolate
  }

  // ---------- Helper to generate pre-filled WhatsApp order message ----------
  static String generateWhatsAppMessage(Order order, String vendorName) {
    final orderId = order.id ?? generateOrderId();
    return "Hello $vendorName, I'd like to order Order Ref: #$orderId from Lomoven.";
  }
}
