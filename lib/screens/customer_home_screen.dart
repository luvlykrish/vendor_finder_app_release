import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lomoven/helpers/session_helper.dart';
import '../services/vendor_api.dart';
import 'vendor_details_screen.dart';
import '../models/vendor.dart';
import '../models/category.dart';
import '../helpers/util_helper.dart';
import 'user_type_selection_page.dart';
import '../services/order_service.dart';
import 'package:geocoding/geocoding.dart';

class CustomerHomeScreen extends StatelessWidget {
  final String phone;
  final bool showAppBar;

  const CustomerHomeScreen({
    super.key,
    required this.phone,
    this.showAppBar = true,
  });

  Future<void> _logout(BuildContext context) async {
    await SessionHelper.clearSession();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const UserTypeSelectionPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = CustomerVendorFinderContent(phone: phone);

    // ✅ Hide AppBar when shown inside tab
    if (!showAppBar) return content;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Vendor Finder"),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: content,
    );
  }
}

/// ✅ This is your actual vendor finder logic (same as your old CustomerHomeScreen)
class CustomerVendorFinderContent extends StatefulWidget {
  final String phone;
  const CustomerVendorFinderContent({super.key, required this.phone});

  @override
  State<CustomerVendorFinderContent> createState() =>
      _CustomerVendorFinderContentState();
}

class _CustomerVendorFinderContentState
    extends State<CustomerVendorFinderContent> {
  List<dynamic> vendors = [];
  bool isLoading = true;
  final orderId = OrderService.generateOrderId();
  bool filterAvailableOnly =
      true; // Set to true by default to show available vendors
  bool isRangeFilterEnabled =
      false; // New flag to enable/disable range filtering
  bool filterHomeDeliveryOnly = false;
  bool isFilterExpanded = false; // ✅ NEW: Track filter expansion state
  String? filterCategory;
  String filterBusinessText = '';
  double? customerLat;
  double? customerLng;
  RangeValues filterRange = const RangeValues(
    0.0,
    10.0,
  ); // Default range 0-10km
  final categories = Category.predefined();
  Category? selectedCategory;
  int pageNumber = 1;
  final int pageSize = 15; // Items per page
  List<dynamic> displayedVendors = [];
  String? _locationName;
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _initCustomerLocation();

    if (mounted) {
      await _fetchVendors();
    }
  }

  List<dynamic> get filteredVendors => vendors;

  List<dynamic> get paginatedVendors {
    final filtered = filteredVendors;
    final startIndex = (pageNumber - 1) * pageSize;
    final endIndex = (startIndex + pageSize).clamp(0, filtered.length);
    return filtered.sublist(startIndex.clamp(0, filtered.length), endIndex);
  }

  int get totalPages => (filteredVendors.length / pageSize).ceil();

  void goToPage(int page) {
    setState(() {
      pageNumber = page.clamp(1, totalPages.clamp(1, 999));
    });
  }

  Future<void> _initCustomerLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => isLoading = false);
      return;
    }

    // Check permissions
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

    // ✅ Get highly accurate current position
    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.best,
    );

    setState(() {
      customerLat = pos.latitude;
      customerLng = pos.longitude;
    });

    // ✅ Reverse geocode to get street + city + state + country
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final street = place.street ?? '';
        final subLocality = place.subLocality ?? '';
        final city = place.locality ?? '';
        final state = place.administrativeArea ?? '';
        final postal = place.postalCode ?? '';
        final country = place.country ?? '';

        // Combine parts cleanly
        final parts = [
          if (street.isNotEmpty) street,
          if (subLocality.isNotEmpty) subLocality,
          if (city.isNotEmpty) city,
          if (state.isNotEmpty) state,
          if (postal.isNotEmpty) postal,
          if (country.isNotEmpty) country,
        ];

        setState(() {
          _locationName = parts.join(', ');
        });
      }
    } catch (e) {
      debugPrint("Error fetching location name: $e");
    }
  }

  Future<void> _fetchVendors() async {
    try {
      final filteredVendors = await getFilteredVendors(
        available: filterAvailableOnly,
        homeDelivery: filterHomeDeliveryOnly,
        category: selectedCategory?.name == 'Any'
            ? null
            : selectedCategory?.name,
        query: filterBusinessText.isEmpty ? null : filterBusinessText,
        lat: isRangeFilterEnabled ? customerLat : null,
        lng: isRangeFilterEnabled ? customerLng : null,
        maxDistanceKm: isRangeFilterEnabled && filterRange.end < 5000.0
            ? filterRange.end
            : null,
      );

      // Convert Vendor objects to Map for the UI
      List vendorMaps = filteredVendors.map((v) => v.toJson()).toList();

      // Add distance to each vendor
      if (customerLat != null && customerLng != null) {
        for (var vendor in vendorMaps) {
          final lat = double.tryParse(vendor["latitude"]?.toString() ?? "");
          final lng = double.tryParse(vendor["longitude"]?.toString() ?? "");
          if (lat != null && lng != null) {
            try {
              final distanceKm = UtilHelper.haversineDistance(
                customerLat!,
                customerLng!,
                lat,
                lng,
              );
              vendor["distanceKm"] = distanceKm;
            } catch (e) {
              debugPrint(
                "⚠️ Distance calc failed for ${vendor["businessName"]}: $e",
              );
              vendor["distanceKm"] = null;
            }
          } else {
            vendor["distanceKm"] = null;
          }
        }

        // If range filter is enabled, filter out vendors
        if (isRangeFilterEnabled) {
          vendorMaps = vendorMaps.where((vendor) {
            final d = vendor["distanceKm"];
            return d != null && d <= filterRange.end;
          }).toList();
        }
      }

      setState(() {
        vendors = vendorMaps;
        isLoading = false;
      });
    } catch (e, stack) {
      debugPrint("Error fetching vendors: $e");
      debugPrint("Stack trace: $stack");
      setState(() => isLoading = false);
    }
  }

  String _formatDistance(double? km) {
    if (km == null) return "N/A";
    if (km < 1) {
      return "${(km * 1000).toStringAsFixed(0)} m";
    }
    return "${km.toStringAsFixed(1)} km";
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (customerLat == null || customerLng == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            "Fetching your location... Please ensure GPS is enabled.",
            style: TextStyle(fontSize: 16, color: Colors.black54),
          ),
        ),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Your Location",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  if (_locationName != null)
                    Text(
                      _locationName!,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    "Lat: ${customerLat?.toStringAsFixed(6) ?? '--'}, "
                    "Lng: ${customerLng?.toStringAsFixed(6) ?? '--'}",
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),

          // ✅ COLLAPSIBLE FILTER SECTION
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: ExpansionTile(
              initiallyExpanded: isFilterExpanded,
              onExpansionChanged: (expanded) {
                setState(() {
                  isFilterExpanded = expanded;
                });
              },
              title: const Text(
                "🔍 Filters",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ✅ Card with Available and Home Delivery switches
                      Card(
                        elevation: 1,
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
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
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
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        'Delivery',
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
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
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

                      const SizedBox(height: 12),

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

                      const SizedBox(height: 12),

                      // Range filter
                      Row(
                        children: [
                          Expanded(
                            child: CheckboxListTile(
                              title: const Text('Enable Range Filter'),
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
                                      filterRange.end.clamp(
                                        filterRange.start,
                                        50.0,
                                      ),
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
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Vendor List with Pagination
          Expanded(
            child: paginatedVendors.isEmpty
                ? const Center(child: Text("No vendors found"))
                : ListView.builder(
                    itemCount: paginatedVendors.length,
                    itemBuilder: (context, index) {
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

                                        if (vendor["distanceKm"] != null)
                                          Row(
                                            children: [
                                              Text(
                                                "📏 ${_formatDistance(vendor["distanceKm"])}",
                                                style: const TextStyle(
                                                  fontStyle: FontStyle.italic,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.map,
                                                  color: Colors.blueAccent,
                                                  size: 22,
                                                ),
                                                tooltip: "View vendor on map",
                                                onPressed: () {
                                                  final lat = double.tryParse(
                                                    vendor["latitude"]
                                                            ?.toString() ??
                                                        "",
                                                  );
                                                  final lng = double.tryParse(
                                                    vendor["longitude"]
                                                            ?.toString() ??
                                                        "",
                                                  );
                                                  if (lat != null &&
                                                      lng != null) {
                                                    UtilHelper.openMap(
                                                      context,
                                                      lat,
                                                      lng,
                                                    );
                                                  } else {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          "Vendor location not available",
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                },
                                              ),
                                              const Text(
                                                "View on Map",
                                                style: TextStyle(
                                                  color: Colors.blueAccent,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Action Buttons
                              Row(
                                children: UtilHelper.buildContactButtons(
                                  context,
                                  vendor,
                                ),
                              ),

                              const SizedBox(height: 4),

                              // Navigate to details
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  child: const Text("View Details"),
                                  onPressed: () async {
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

          // Pagination Controls
          if (filteredVendors.isNotEmpty && totalPages > 1)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade300,
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Page info
                  Text(
                    'Page $pageNumber of $totalPages',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  // Page controls
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Previous button
                      IconButton(
                        icon: const Icon(Icons.chevron_left, size: 20),
                        onPressed: pageNumber > 1
                            ? () => goToPage(pageNumber - 1)
                            : null,
                        color: Colors.orange,
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                      ),

                      // Page number display
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Text(
                          '$pageNumber',
                          style: TextStyle(
                            color: Colors.orange.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),

                      // Next button
                      IconButton(
                        icon: const Icon(Icons.chevron_right, size: 20),
                        onPressed: pageNumber < totalPages
                            ? () => goToPage(pageNumber + 1)
                            : null,
                        color: Colors.orange,
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
