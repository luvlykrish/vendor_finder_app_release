import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'vendor_details_screen.dart';
import '../models/vendor.dart';
import 'vendor_login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CustomerHomeScreen extends StatefulWidget {
  final String phone; // customer phone from login
  const CustomerHomeScreen({super.key, required this.phone});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  GoogleMapController? _mapController;
  LatLng? customerLocation;
  List<dynamic> vendors = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _initCustomerLocation();
  }

  Future<void> _initCustomerLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => isLoading = false);
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => isLoading = false);
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => isLoading = false);
      return;
    }

    final pos = await Geolocator.getCurrentPosition();
    setState(() {
      customerLocation = LatLng(pos.latitude, pos.longitude);
    });

    _fetchVendors();
  }

  Future<void> _fetchVendors() async {
    try {
      final response = await http.get(
        Uri.parse(
          "https://mac-draughtier-nonmyopically.ngrok-free.app/api/vendors",
        ),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // ✅ Filter: only vendorType == "vendor"
        final filtered = (data as List)
            .where((v) => v["vendorType"] == "vendor")
            .toList();

        setState(() {
          vendors = filtered;
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Error fetching vendors: $e");
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (customerLocation == null) {
      return const Scaffold(
        body: Center(child: Text("Location not available")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Vendor Finder"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();

              if (!mounted) return; // ✅ ensure widget is still active
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const VendorLoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Google Map
          SizedBox(
            height: 250,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: customerLocation!,
                zoom: 14,
              ),
              onMapCreated: (controller) => _mapController = controller,
              markers: {
                Marker(
                  markerId: const MarkerId("customer"),
                  position: customerLocation!,
                  infoWindow: const InfoWindow(title: "You are here"),
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueBlue,
                  ),
                ),
                ...vendors.map((vendor) {
                  final lat = double.tryParse(vendor["latitude"].toString());
                  final lng = double.tryParse(vendor["longitude"].toString());
                  if (lat == null || lng == null) {
                    return const Marker(markerId: MarkerId("invalid"));
                  }
                  return Marker(
                    markerId: MarkerId(vendor["id"].toString()),
                    position: LatLng(lat, lng),
                    infoWindow: InfoWindow(title: vendor["name"]),
                  );
                }).toSet(),
              },
            ),
          ),

          // Vendor list
          Expanded(
            child: vendors.isEmpty
                ? const Center(child: Text("No vendors found"))
                : ListView.builder(
                    itemCount: vendors.length,
                    itemBuilder: (context, index) {
                      final vendor = vendors[index];
                      final bool isAvailable = vendor["available"] == true;
                      final String statusText = isAvailable
                          ? "Available"
                          : "Unavailable";
                      final Color statusColor = isAvailable
                          ? Colors.green
                          : Colors.red;

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: ListTile(
                          onTap: () async {
                            final lat = double.tryParse(
                              vendor["latitude"].toString(),
                            );
                            final lng = double.tryParse(
                              vendor["longitude"].toString(),
                            );

                            if (lat != null &&
                                lng != null &&
                                _mapController != null) {
                              await _mapController!.animateCamera(
                                CameraUpdate.newLatLngZoom(
                                  LatLng(lat, lng),
                                  16,
                                ),
                              );
                            }

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => VendorDetailsScreen(
                                  vendor: Vendor.fromJson(vendor),
                                  isAdmin: false,
                                ),
                              ),
                            );
                          },
                          leading: const CircleAvatar(child: Icon(Icons.store)),
                          title: Text(vendor["businessName"] ?? vendor["name"]),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Vendor: ${vendor["name"]}"),
                              Text("Category: ${vendor["category"]}"),
                              if (vendor["address"] != null)
                                Text("📍 ${vendor["address"]}"),
                              Row(
                                children: [
                                  Text(
                                    "Status: $statusText",
                                    style: TextStyle(color: statusColor),
                                  ),
                                  if (vendor["rating"] != null) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.star,
                                      color: Colors.amber,
                                      size: 16,
                                    ),
                                    Text("${vendor["rating"]}/5"),
                                  ],
                                ],
                              ),
                            ],
                          ),
                          trailing: ElevatedButton(
                            onPressed: () async {
                              final Uri telUri = Uri(
                                scheme: 'tel',
                                path: vendor["phone"],
                              );
                              if (await canLaunchUrl(telUri)) {
                                await launchUrl(telUri);
                              }
                            },
                            child: const Text("Call"),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
