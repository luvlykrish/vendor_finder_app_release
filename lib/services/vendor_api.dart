import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/vendor.dart';
import '../helpers/session_helper.dart';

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
  final res = await http.get(uri).timeout(const Duration(seconds: 30));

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
  final res = await http.get(uri).timeout(const Duration(seconds: 30));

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
  final res = await http
      .get(uri, headers: {'Connection': 'keep-alive'})
      .timeout(const Duration(seconds: 30));

  if (res.statusCode != 200 && res.statusCode != 404) {
    throw Exception('Vendor not found: ${res.statusCode}');
  }

  final body = await _parseJson(res.body);

  // Case 1: API returns a single vendor object
  if (body is Map<String, dynamic>) {
    await SessionHelper.saveUserDetails(body);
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
      .timeout(const Duration(seconds: 30));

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
    await SessionHelper.saveUserDetails(parsed);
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
      .timeout(const Duration(seconds: 30));

  if (res.statusCode != 200) {
    throw Exception('Failed to update vendor: ${res.statusCode}');
  }

  final parsed = await _parseJson(res.body);
  if (parsed is Map<String, dynamic>) {
    await SessionHelper.saveUserDetails(parsed);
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
  final res = await http.delete(uri).timeout(const Duration(seconds: 30));

  if (res.statusCode != 200) {
    throw Exception('Failed to delete vendor: ${res.statusCode}');
  }
}

// ---------- GET vendors with server-side filters (with client-side fallback) ----------
/// Attempts to query the backend with optional filter parameters. If the
/// backend call fails (non-200) the function falls back to fetching all
/// vendors and applying the filters locally.
///
/// Parameters:
/// - available: only include vendors where available == true
/// - category: vendor category string (exact match, case-insensitive)
/// - query: search string applied to businessName, name or phone (contains, case-insensitive)
/// - lat/lng/maxDistanceKm: optional location + radius (km) to filter by distance
Future<List<Vendor>> getFilteredVendors({
  bool? available,
  String? category,
  String? query,
  double? lat,
  double? lng,
  double? maxDistanceKm,
  bool? homeDelivery, // ✅ NEW PARAMETER
}) async {
  // First get all vendors and then apply filters
  final base = Uri.parse('$backendBase/api/vendors');
  debugPrint('Fetching vendors from: $base');

  try {
    debugPrint('==== VENDOR API SERVICE ====');
    final res = await http.get(base).timeout(const Duration(seconds: 30));
    debugPrint('Response status: ${res.statusCode}');
    debugPrint('Response body length: ${res.body.length}');

    if (res.statusCode == 200) {
      debugPrint('Parsing response body...');
      final data = await _parseJson(res.body);
      debugPrint('Parsed data type: ${data.runtimeType}');

      if (data is List) {
        debugPrint('Found ${data.length} items in response');
        if (data.isNotEmpty) {
          debugPrint('First item in response: ${data.first}');
        }

        // First filter by vendor type
        var vendors = data
            .where((v) {
              try {
                final map = v as Map<String, dynamic>;
                final type = map['vendorType'];
                debugPrint('Checking vendor type: $type');
                return type == 'vendor';
              } catch (e) {
                debugPrint('Error processing vendor: $e');
                return false;
              }
            })
            .map((e) {
              try {
                final vendor = Vendor.fromJson(e as Map<String, dynamic>);
                debugPrint('Successfully mapped vendor: ${vendor.toJson()}');
                return vendor;
              } catch (e) {
                debugPrint('Error mapping vendor: $e');
                rethrow;
              }
            })
            .toList();

        debugPrint('Found ${vendors.length} vendors after type filter');

        // Apply availability filter
        if (available != null) {
          vendors = vendors
              .where((v) => (v.available ?? false) == available)
              .toList();
          debugPrint('${vendors.length} vendors after availability filter');
        }

        // ✅ Apply homeDelivery filter
        if (homeDelivery != null) {
          vendors = vendors
              .where((v) => (v.homeDelivery ?? false) == homeDelivery)
              .toList();
          debugPrint('${vendors.length} vendors after homeDelivery filter');
        }

        // Apply category filter
        if (category != null && category.isNotEmpty) {
          vendors = vendors
              .where((v) => v.category.toLowerCase() == category.toLowerCase())
              .toList();
          debugPrint('${vendors.length} vendors after category filter');
        }

        // Apply search query
        if (query != null && query.isNotEmpty) {
          final q = query.toLowerCase();
          vendors = vendors.where((v) {
            final searchText = '${v.businessName ?? ''} ${v.name} ${v.phone}'
                .toLowerCase();
            return searchText.contains(q);
          }).toList();
          debugPrint('${vendors.length} vendors after search filter');
        }

        // Apply distance filter if maxDistanceKm is reasonable
        if (lat != null &&
            lng != null &&
            maxDistanceKm != null &&
            maxDistanceKm < 5000.0) {
          vendors = vendors.where((v) {
            if (v.latitude == null || v.longitude == null) {
              return true; // Include vendors without location
            }
            final distance = _distanceKm(lat, lng, v.latitude!, v.longitude!);
            debugPrint('Vendor ${v.name} is ${distance.round()}km away');
            return distance <= maxDistanceKm;
          }).toList();
          debugPrint(
            '${vendors.length} vendors after distance filter (max: ${maxDistanceKm}km)',
          );
        } else {
          debugPrint('Skipping distance filter - no distance limit applied');
        }

        return vendors;
      }
      throw Exception('Invalid vendors response: ${res.body}');
    }
    throw Exception('Server returned ${res.statusCode}');
  } catch (e) {
    debugPrint('Error fetching vendors: $e');
    rethrow; // Propagate error to UI
  }
}

double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
  // Haversine formula
  const R = 6371.0; // Earth's radius in km
  final dLat = _deg2rad(lat2 - lat1);
  final dLon = _deg2rad(lon2 - lon1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_deg2rad(lat1)) *
          math.cos(_deg2rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return R * c;
}

double _deg2rad(double deg) => deg * (math.pi / 180.0);
