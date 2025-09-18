import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'vendor_details_screen.dart';
import '../models/vendor.dart';
import 'user_type_selection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CustomerHomeScreen extends StatefulWidget {
  final String phone;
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

  Future<void> _launchWhatsApp(String phone, String businessName) async {
    final normalized = phone.startsWith('91') || phone.startsWith('+91')
        ? phone.replaceAll('+', '')
        : '91$phone';
    final url = Uri.parse("https://wa.me/$normalized?text=Hi%20$businessName");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      debugPrint('Could not launch WhatsApp');
    }
  }

  Future<void> _launchCatalog(String catalogUrl) async {
    if (catalogUrl.isEmpty) return;
    final uri = Uri.parse(catalogUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      debugPrint('Could not open catalog');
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
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (_) => const UserTypeSelectionPage(),
                ),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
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
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 3,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Vendor Info
                              Row(
                                children: [
                                  const CircleAvatar(
                                    radius: 26,
                                    backgroundColor: Colors.orangeAccent,
                                    child: Icon(
                                      Icons.store,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          vendor["businessName"] ??
                                              vendor["name"],
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                        Text("Vendor: ${vendor["name"]}"),
                                        Text("Category: ${vendor["category"]}"),
                                        if (vendor["address"] != null)
                                          Text("📍 ${vendor["address"]}"),
                                        Text(
                                          "Status: $statusText",
                                          style: TextStyle(
                                            color: statusColor,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Action Buttons
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        minimumSize: const Size.fromHeight(40),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(Icons.chat),
                                      label: const Text("WhatsApp"),
                                      onPressed: () {
                                        _launchWhatsApp(
                                          vendor["phone"] ?? "",
                                          vendor["businessName"] ??
                                              vendor["name"] ??
                                              "",
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.orange,
                                        minimumSize: const Size.fromHeight(40),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(Icons.menu_book),
                                      label: const Text("Menu"),
                                      onPressed: () {
                                        final catalogUrl =
                                            vendor["whatsappCatalogUrl"] ??
                                            vendor["catalogUrl"] ??
                                            "";
                                        if (catalogUrl.isNotEmpty) {
                                          _launchCatalog(catalogUrl);
                                        } else {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                "No menu/catalog available",
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),

                              // Navigate to details
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  child: const Text("View Details"),
                                  onPressed: () async {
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
                                ),
                              ),
                            ],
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
