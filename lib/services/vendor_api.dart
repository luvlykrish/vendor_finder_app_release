import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/vendor.dart';

// Change this to your PC LAN IP when testing on a physical device
// const String backendBase = 'http://10.0.2.2:8080';
const String backendBase =
    'https://mac-draughtier-nonmyopically.ngrok-free.app';

// ---------- Utility to decode JSON off main thread ----------
Future<dynamic> _parseJson(String body) async {
  return compute(jsonDecode, body); // runs in background isolate
}

// ---------- GET available vendors ----------
Future<List<Vendor>> getAvailableVendors() async {
  final uri = Uri.parse('$backendBase/api/vendors/available');
  final res = await http.get(uri).timeout(const Duration(seconds: 15));

  if (res.statusCode != 200) {
    throw Exception('Failed to load vendors: ${res.statusCode}');
  }

  final data = await _parseJson(res.body);
  if (data is List) {
    return data.map((e) => Vendor.fromJson(e as Map<String, dynamic>)).toList();
  }
  throw Exception('Invalid vendors response: ${res.body}');
}

// ---------- GET all vendors ----------
Future<List<Vendor>> getAllVendors() async {
  final uri = Uri.parse('$backendBase/api/vendors');
  final res = await http.get(uri).timeout(const Duration(seconds: 15));

  if (res.statusCode != 200) {
    throw Exception('Failed to load vendors: ${res.statusCode}');
  }

  final data = await _parseJson(res.body);
  if (data is List) {
    return data.map((e) => Vendor.fromJson(e as Map<String, dynamic>)).toList();
  }
  throw Exception('Invalid vendors response: ${res.body}');
}

// ---------- GET vendor by phone ----------
Future<Vendor> getVendorByPhone(String phone) async {
  final uri = Uri.parse('$backendBase/api/vendors/lookup/$phone');
  final res = await http.get(uri).timeout(const Duration(seconds: 15));

  if (res.statusCode != 200) {
    throw Exception('Vendor not found: ${res.statusCode}');
  }

  final body = await _parseJson(res.body);

  // Case 1: API returns a single vendor object
  if (body is Map<String, dynamic>) {
    return Vendor.fromJson(body);
  }

  // Case 2: API returns a list of vendors
  if (body is List && body.isNotEmpty) {
    final first = body.first;
    if (first is Map<String, dynamic>) {
      return Vendor.fromJson(first);
    }
  }

  throw Exception('Invalid vendor response format: ${res.body}');
}

// ---------- REGISTER vendor ----------
Future<Vendor> registerVendor(Vendor v) async {
  final uri = Uri.parse('$backendBase/api/vendors/register');
  final res = await http
      .post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(v.toJson()),
      )
      .timeout(const Duration(seconds: 15));

  if (res.statusCode != 200 && res.statusCode != 201) {
    throw Exception('Failed to register vendor: ${res.statusCode}');
  }

  if (res.body.trim().isEmpty) {
    // Backend returned empty body → build vendor from submitted data
    return Vendor(
      id: null,
      name: v.name,
      category: v.category,
      phone: v.phone,
      latitude: v.latitude,
      longitude: v.longitude,
      available: v.available,
    );
  }

  final parsed = await _parseJson(res.body);
  if (parsed is Map<String, dynamic>) {
    return Vendor.fromJson({...v.toJson(), ...parsed});
  }

  throw Exception('Invalid register response: ${res.body}');
}

// ---------- UPDATE vendor ----------
Future<Vendor> updateVendor(String id, Map<String, dynamic> patch) async {
  final uri = Uri.parse('$backendBase/api/vendors/$id');
  final res = await http
      .put(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(patch),
      )
      .timeout(const Duration(seconds: 15));

  if (res.statusCode != 200) {
    throw Exception('Failed to update vendor: ${res.statusCode}');
  }

  final parsed = await _parseJson(res.body);
  if (parsed is Map<String, dynamic>) {
    return Vendor.fromJson(parsed);
  }

  throw Exception('Invalid update response: ${res.body}');
}

// ---------- Simulate OTP (for testing only) ----------
Future<bool> simulateSendOtp(String phone) async {
  await Future.delayed(const Duration(seconds: 1));
  return true;
}

// ---------- DELETE vendor ----------
Future<void> deleteVendor(String id) async {
  final uri = Uri.parse('$backendBase/api/vendors/$id');
  final res = await http.delete(uri).timeout(const Duration(seconds: 15));

  if (res.statusCode != 200) {
    throw Exception('Failed to delete vendor: ${res.statusCode}');
  }
}
