import 'package:flutter/material.dart';
import 'package:lomoven/helpers/session_helper.dart';
import '../helpers/whatsapp_helper.dart';
import '../helpers/util_helper.dart';
import '../models/vendor.dart';
import '../services/vendor_api.dart';
import 'user_type_selection_page.dart';
import 'vendor_details_screen.dart';
import 'dart:async';
import 'package:geocoding/geocoding.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:io';

class VendorProfileScreen extends StatefulWidget {
  final Vendor vendor;
  const VendorProfileScreen({super.key, required this.vendor});

  @override
  State<VendorProfileScreen> createState() => _VendorProfileScreenState();
}

class _VendorProfileScreenState extends State<VendorProfileScreen>
    with SingleTickerProviderStateMixin {
  late Vendor _vendor;
  bool _checkedIn = false;
  bool _available = true;
  bool _availabilityUpdating = false;
  bool _homeDelivery = false;
  bool _homeDeliveryUpdating = false;
  final TextEditingController _locController = TextEditingController();
  late TabController _tabController;
  Timer? _liveLocationTimer;
  bool _initializing = true;
  bool _isCheckingIn = false;
  String? _locationName;

  @override
  void initState() {
    super.initState();
    _vendor = widget.vendor;
    _checkedIn = _vendor.checkedIn ?? false;
    _available = _vendor.available ?? false;
    _homeDelivery = _vendor.homeDelivery ?? false;
    SessionHelper.saveSession(
      _vendor.id ?? 'unknown',
      _vendor.phone,
      "vendor",
      _vendor.name,
    );
    if (_vendor.latitude != null && _vendor.longitude != null) {
      _locController.text = '${_vendor.latitude}, ${_vendor.longitude}';
    }

    // Use a single TabController for both TabBar and TabBarView
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(() {
        // Rebuild when index changes (keeps UI in sync)
        if (mounted) setState(() {});
      });

    _initializeVendorLocation();
  }

  Future<void> _initializeVendorLocation() async {
    if (_checkedIn && (_vendor.latitude == null || _vendor.longitude == null)) {
      final pos = await UtilHelper.getCurrentLocation(context);
      if (pos != null) {
        setState(() {
          _locController.text = "${pos.latitude}, ${pos.longitude}";
        });
        await updateVendor(_vendor.id ?? '', {
          'latitude': pos.latitude,
          'longitude': pos.longitude,
        });

        // ✅ Fetch and display full address
        await _fetchReadableAddress(pos.latitude, pos.longitude);
      }
    } else if (_vendor.latitude != null && _vendor.longitude != null) {
      _locController.text = "${_vendor.latitude}, ${_vendor.longitude}";
      await _fetchReadableAddress(_vendor.latitude!, _vendor.longitude!);
    }
    setState(() => _initializing = false);
  }

  Future<void> _fetchReadableAddress(double lat, double lng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);

      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final street = p.street ?? '';
        final subLocality = p.subLocality ?? '';
        final city = p.locality ?? '';
        final state = p.administrativeArea ?? '';
        final postal = p.postalCode ?? '';
        final country = p.country ?? '';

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
      debugPrint("Error getting address: $e");
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _liveLocationTimer?.cancel();
    super.dispose();
  }

  Future<void> _toggleAvailability(bool value) async {
    debugPrint("Toggling availability to $value");
    if (!_checkedIn) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Check-in Required"),
          content: const Text("Please check-in first to be available."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("OK"),
            ),
          ],
        ),
      );
      return;
    }
    setState(() => _availabilityUpdating = true);
    try {
      final updated = await updateVendor(_vendor.id ?? '', {
        'available': value,
      });
      if (!mounted) return;
      setState(() {
        _vendor = updated;
        _available = updated.available ?? value;
      });
    } finally {
      if (mounted) setState(() => _availabilityUpdating = false);
    }
  }

  void startLiveLocationUpdates() {
    stopLiveLocationUpdates(); // prevent duplicates
    _liveLocationTimer = Timer.periodic(const Duration(minutes: 2), (_) async {
      if (!_checkedIn) return;

      final pos = await UtilHelper.getCurrentLocation(context);
      if (pos == null) return;

      // Update backend silently
      await updateVendor(_vendor.id ?? '', {
        'latitude': pos.latitude,
        'longitude': pos.longitude,
      });

      if (mounted) {
        setState(() {
          _locController.text = "${pos.latitude}, ${pos.longitude}";
        });
      }
    });
  }

  void stopLiveLocationUpdates() {
    _liveLocationTimer?.cancel();
    _liveLocationTimer = null;
  }

  Future<void> _updateOrderPreference(String preference) async {
    setState(() {
      _vendor = _vendor.copyWith(orderPreference: preference);
    });

    try {
      final updated = await updateVendor(_vendor.id ?? '', {
        'orderPreference': preference,
      });
      if (!mounted) return;
      setState(() {
        _vendor = updated;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update preference: $e')),
      );
    }
  }

  Future<void> _toggleHomeDelivery(bool value) async {
    setState(() => _homeDeliveryUpdating = true);
    try {
      final updated = await updateVendor(_vendor.id ?? '', {
        'homeDelivery': value,
      });
      if (!mounted) return;
      setState(() {
        _vendor = updated;
        _homeDelivery = updated.homeDelivery ?? value;
      });
    } finally {
      if (mounted) setState(() => _homeDeliveryUpdating = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    try {
      // Show dialog to choose between camera and gallery
      final source = await showDialog<ImageSource>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Select Photo Source'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      );

      if (source == null) return;

      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      // Show loading
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Uploading photo...')));

      // Convert to base64
      final bytes = await File(pickedFile.path).readAsBytes();
      final base64Image = 'data:image/jpeg;base64,${base64Encode(bytes)}';

      // Update vendor with photo
      final updated = await updateVendor(_vendor.id ?? '', {
        'photoUrl': base64Image,
      });

      if (!mounted) return;
      setState(() => _vendor = updated);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo updated successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to upload photo: $e')));
    }
  }

  Future<void> _checkIn() async {
    setState(() => _isCheckingIn = true);

    try {
      final pos = await UtilHelper.getCurrentLocation(context);
      if (pos == null) {
        setState(() => _isCheckingIn = false);
        return;
      }

      setState(() {
        _checkedIn = true;
        _available = true;
        _locController.text = "${pos.latitude}, ${pos.longitude}";
      });

      final updated = await updateVendor(_vendor.id ?? '', {
        'latitude': pos.latitude,
        'longitude': pos.longitude,
        'available': true,
        'checkedIn': true,
      });

      if (!mounted) return;
      setState(() => _vendor = updated);

      // Start live location updates
      startLiveLocationUpdates();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Check-in successful! Live location started."),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to check-in: $e")));
    } finally {
      if (mounted) setState(() => _isCheckingIn = false);
    }
  }

  Future<void> _checkOut() async {
    setState(() {
      _checkedIn = false;
      _available = false;
      _locController.clear();
    });

    stopLiveLocationUpdates(); // ✅ stop refreshing when checked out

    final updated = await updateVendor(_vendor.id ?? '', {
      'latitude': null,
      'longitude': null,
      'available': false,
      'checkedIn': false,
    });
    if (!mounted) return;
    setState(() => _vendor = updated);
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Vendor Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              SessionHelper.clearSession();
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Container(
            alignment: Alignment.center,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(30),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.orange,
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              indicator: BoxDecoration(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(30),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              tabs: const [
                Tab(text: 'Check-in'),
                Tab(text: 'Profile'),
              ],
            ),
          ),
        ),
      ),

      body: TabBarView(
        controller: _tabController, // ✅ same controller
        children: [
          // Map / Check-in Tab (unchanged — your full widgets)
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),

                // Photo on left, Name and Phone on right
                Row(
                  children: [
                    // Profile Photo with Click to Upload
                    GestureDetector(
                      onTap: _pickAndUploadPhoto,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: Colors.orange.shade100,
                            backgroundImage:
                                _vendor.photoUrl != null &&
                                    _vendor.photoUrl!.isNotEmpty
                                ? MemoryImage(
                                    base64Decode(
                                      _vendor.photoUrl!.contains(',')
                                          ? _vendor.photoUrl!.split(',')[1]
                                          : _vendor.photoUrl!,
                                    ),
                                  )
                                : null,
                            child:
                                _vendor.photoUrl == null ||
                                    _vendor.photoUrl!.isEmpty
                                ? const Icon(
                                    Icons.person,
                                    size: 48,
                                    color: Colors.orange,
                                  )
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Name and Phone on right
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _vendor.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _vendor.phone,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                          if (_vendor.businessName != null &&
                              _vendor.businessName!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              _vendor.businessName!,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[500],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Available + Home Delivery card + Order Preference
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Availability + Home Delivery Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Switch(
                                  value: _available,
                                  onChanged: _availabilityUpdating
                                      ? null
                                      : _toggleAvailability,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _available ? "Available" : "Not Available",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _available
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                                if (_availabilityUpdating)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 8.0),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Row(
                              children: [
                                Switch(
                                  value: _homeDelivery,
                                  onChanged: _homeDeliveryUpdating
                                      ? null
                                      : _toggleHomeDelivery,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "Home Delivery",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _homeDelivery
                                        ? Colors.green
                                        : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Preferred Order Method
                        const Text(
                          'Preferred Order Method',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              fit: FlexFit.tight,
                              child: GestureDetector(
                                onTap: () => _updateOrderPreference('call'),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Radio<String>(
                                      value: 'call',
                                      groupValue: _vendor.orderPreference,
                                      onChanged: (value) {
                                        if (value != null) {
                                          _updateOrderPreference(value);
                                        }
                                      },
                                    ),
                                    Flexible(
                                      child: Text(
                                        'Call',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Flexible(
                              fit: FlexFit.tight,
                              child: GestureDetector(
                                onTap: () => _updateOrderPreference('whatsapp'),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Radio<String>(
                                      value: 'whatsapp',
                                      groupValue: _vendor.orderPreference,
                                      onChanged: (value) {
                                        if (value != null) {
                                          _updateOrderPreference(value);
                                        }
                                      },
                                    ),
                                    Flexible(
                                      child: Text(
                                        'WhatsApp',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Flexible(
                              fit: FlexFit.tight,
                              child: GestureDetector(
                                onTap: () => _updateOrderPreference('any'),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Radio<String>(
                                      value: 'any',
                                      groupValue: _vendor.orderPreference,
                                      onChanged: (value) {
                                        if (value != null) {
                                          _updateOrderPreference(value);
                                        }
                                      },
                                    ),
                                    Flexible(
                                      child: Text(
                                        'Any',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 4),
                        const Text(
                          'Customers will contact you using your selected method.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Check-in / Check-out Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Set Status',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: const [
                            Icon(Icons.location_on),
                            SizedBox(width: 8),
                            Text('Live Location'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_locationName != null) ...[
                          Text(
                            _locationName!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        TextField(
                          controller: _locController,
                          readOnly: true,
                          decoration: const InputDecoration(
                            hintText: 'Current Location',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: (_checkedIn || _isCheckingIn)
                                    ? null
                                    : _checkIn,
                                child: _isCheckingIn
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Check-in'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: !_checkedIn ? null : _checkOut,
                                child: const Text('Check-out'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Menu / Catalogue
                GestureDetector(
                  onTap: () async {
                    final shouldProceed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        title: const Text(
                          "Maintain Your Menu on WhatsApp",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        content: const Text(
                          "You’ll be redirected to your WhatsApp business catalog.\n\n"
                          "Make sure to keep your menu updated there for customers to view your latest offerings.",
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text("Cancel"),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text("Open WhatsApp"),
                          ),
                        ],
                      ),
                    );

                    if (shouldProceed == true) {
                      try {
                        await WhatsAppHelper.launchCatalog(
                          context,
                          _vendor.phone,
                          _vendor.businessName ?? _vendor.name,
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to open WhatsApp: $e'),
                          ),
                        );
                      }
                    }
                  },
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    elevation: 3,
                    child: const ListTile(
                      leading: Icon(Icons.menu_book, color: Colors.green),
                      title: Text("Menu / Catalogue"),
                      trailing: Icon(Icons.arrow_forward_ios, size: 18),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Profile Tab: Always load latest vendor data
          FutureBuilder<Vendor>(
            future: getVendorByPhone(_vendor.phone),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(
                  child: Text('Error loading profile: ${snapshot.error}'),
                );
              } else if (!snapshot.hasData) {
                return const Center(child: Text('Vendor not found'));
              }

              final freshVendor = snapshot.data!;
              return VendorDetailsScreen(
                vendor: freshVendor,
                isVendor: true,
                showLogout: false,
              );
            },
          ),
        ],
      ),
    );
  }
}
