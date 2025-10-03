import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/vendor_api.dart';
import 'vendor_details_screen.dart';
import '../models/vendor.dart';
import '../models/category.dart';
import '../helpers/whatsapp_helper.dart';
import 'user_type_selection_page.dart';
import '../models/order.dart';
import '../services/order_service.dart';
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
  final orderId = OrderService.generateOrderId();
  bool filterAvailableOnly =
      true; // Set to true by default to show available vendors
  bool isRangeFilterEnabled =
      false; // New flag to enable/disable range filtering
  bool filterHomeDeliveryOnly = false;
  String? filterCategory;
  String filterBusinessText = '';
  RangeValues filterRange = const RangeValues(
    0.0,
    10.0,
  ); // Default range 0-10km
  final categories = Category.predefined();
  Category? selectedCategory;
  int pageNumber = 1;
  final int pageSize = 5; // Reduced page size to show fewer items per page
  List<dynamic> displayedVendors = [];
  @override
  void initState() {
    super.initState();
    _initCustomerLocation();
  }

  List<dynamic> get filteredVendors => vendors;

  List<dynamic> get paginatedVendors {
    final filtered = filteredVendors;
    final endIndex = (pageNumber * pageSize).clamp(0, filtered.length);
    return filtered.take(endIndex).toList();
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
      debugPrint('==== FETCHING VENDORS ====');
      debugPrint('Filters:');
      debugPrint('- Available Only: $filterAvailableOnly');
      debugPrint('- Home Delivery Only: $filterHomeDeliveryOnly');
      debugPrint('- Category: ${selectedCategory?.name}');
      debugPrint('- Search Text: "$filterBusinessText"');
      debugPrint(
        '- Location: ${customerLocation?.latitude}, ${customerLocation?.longitude}',
      );
      debugPrint('- Range: ${filterRange.end}km');

      final filteredVendors = await getFilteredVendors(
        available: filterAvailableOnly,
        homeDelivery: filterHomeDeliveryOnly,
        category: selectedCategory?.name == 'Any'
            ? null
            : selectedCategory?.name,
        query: filterBusinessText.isEmpty ? null : filterBusinessText,
        lat: isRangeFilterEnabled ? customerLocation?.latitude : null,
        lng: isRangeFilterEnabled ? customerLocation?.longitude : null,
        maxDistanceKm: isRangeFilterEnabled && filterRange.end < 5000.0
            ? filterRange.end
            : null, // Only apply distance filter if enabled and range is reasonable
      );

      debugPrint('Received ${filteredVendors.length} vendors from service');
      if (filteredVendors.isNotEmpty) {
        debugPrint('First vendor details: ${filteredVendors.first.toJson()}');
      } else {
        debugPrint('No vendors returned from service');
      }

      // Convert Vendor objects to Map for the UI
      final vendorMaps = filteredVendors.map((v) => v.toJson()).toList();
      debugPrint('Converted ${vendorMaps.length} vendors to maps');
      if (vendorMaps.isNotEmpty) {
        debugPrint('First vendor map: ${vendorMaps.first}');
      }

      setState(() {
        vendors = vendorMaps;
        isLoading = false;
      });
      debugPrint('==== FETCH COMPLETE ====\n');
    } catch (e, stack) {
      debugPrint("Error fetching vendors: $e");
      debugPrint("Stack trace: $stack");
      setState(() => isLoading = false);
    }
  }

  Future<void> handleOrderNow(
    BuildContext context,
    Map<String, dynamic> vendor,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final vendorPhone = vendor["phone"] ?? "";
    final customerPhone = prefs.getString('phone') ?? "";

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
        automaticallyImplyLeading: false,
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

          // Filter Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ Card with Available and Home Delivery switches
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Available Only
                        Flexible(
                          child: Row(
                            children: [
                              Switch(
                                value: filterAvailableOnly,
                                onChanged: (val) {
                                  setState(() {
                                    filterAvailableOnly = val;
                                    pageNumber = 1;
                                  });
                                  _fetchVendors();
                                },
                                materialTapTargetSize: MaterialTapTargetSize
                                    .shrinkWrap, // smaller switch
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Available',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Home Delivery Only
                        Flexible(
                          child: Row(
                            children: [
                              Switch(
                                value: filterHomeDeliveryOnly,
                                onChanged: (val) {
                                  setState(() {
                                    filterHomeDeliveryOnly = val;
                                    pageNumber = 1;
                                  });
                                  _fetchVendors();
                                },
                                materialTapTargetSize: MaterialTapTargetSize
                                    .shrinkWrap, // smaller switch
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Home Delivery',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Category dropdown
                DropdownButtonFormField<Category>(
                  decoration: const InputDecoration(labelText: 'Category'),
                  initialValue: selectedCategory,
                  items: categories
                      .map(
                        (cat) => DropdownMenuItem<Category>(
                          value: cat,
                          child: Text(cat.name),
                        ),
                      )
                      .toList(),
                  onChanged: (Category? newCat) {
                    setState(() {
                      selectedCategory = newCat;
                      pageNumber = 1;
                    });
                    _fetchVendors();
                  },
                ),

                // Search Business
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search Business',
                  ),
                  onChanged: (val) {
                    setState(() {
                      filterBusinessText = val;
                      pageNumber = 1;
                    });
                    _fetchVendors();
                  },
                ),

                // Range filter
                Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        title: const Text('Enable Map Range Filter'),
                        value: isRangeFilterEnabled,
                        onChanged: (bool? value) {
                          setState(() {
                            isRangeFilterEnabled = value ?? false;
                            pageNumber = 1;
                          });
                          _fetchVendors();
                        },
                      ),
                    ),
                  ],
                ),
                if (isRangeFilterEnabled)
                  Row(
                    children: [
                      const Text('Range (km):'),
                      Expanded(
                        child: Column(
                          children: [
                            RangeSlider(
                              values: RangeValues(
                                filterRange.start.clamp(0.0, 50.0),
                                filterRange.end.clamp(filterRange.start, 50.0),
                              ),
                              min: 0.0,
                              max: 50.0,
                              divisions: 50,
                              labels: RangeLabels(
                                '${filterRange.start.toStringAsFixed(1)} km',
                                '${filterRange.end.toStringAsFixed(1)} km',
                              ),
                              onChanged: (RangeValues values) {
                                setState(() {
                                  double start = values.start;
                                  double end = values.end;

                                  start = start.clamp(0.0, 50.0);
                                  end = end.clamp(start, 50.0);

                                  filterRange = RangeValues(start, end);
                                  pageNumber = 1;
                                });
                                _fetchVendors();
                              },
                            ),
                            Text(
                              'Distance: ${filterRange.start.toStringAsFixed(1)} - ${filterRange.end.toStringAsFixed(1)} km',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // Vendor List with Pagination
          Expanded(
            child: paginatedVendors.isEmpty
                ? const Center(child: Text("No vendors found"))
                : ListView.builder(
                    itemCount: paginatedVendors.length + 1,
                    itemBuilder: (context, index) {
                      if (index == paginatedVendors.length &&
                          paginatedVendors.length < filteredVendors.length) {
                        return TextButton(
                          onPressed: () => setState(() => pageNumber++),
                          child: const Text('Load More'),
                        );
                      }
                      if (index >= paginatedVendors.length) {
                        return const SizedBox.shrink();
                      }

                      final vendor = paginatedVendors[index];
                      final bool isAvailable = vendor["available"] == true;
                      final bool homeDelivery = vendor["homeDelivery"] == true;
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
                                        if (homeDelivery) // ✅ NEW
                                          const Text(
                                            "🚚 Home Delivery Available",
                                            style: TextStyle(
                                              color: Colors.green,
                                              fontWeight: FontWeight.bold,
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
                                      label: const Text("Order Now"),
                                      onPressed: () =>
                                          handleOrderNow(context, vendor),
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
                                      onPressed: () async {
                                        try {
                                          await WhatsAppHelper.launchCatalog(
                                            context,
                                            vendor["phone"] ?? "",
                                            vendor["businessName"] ??
                                                vendor["name"] ??
                                                "",
                                          );
                                        } catch (e) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Failed to open WhatsApp: $e',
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
                                          isVendor: false,
                                          showLogout: true,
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
