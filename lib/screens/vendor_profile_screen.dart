import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/vendor.dart';
import 'vendor_details_screen.dart';
import '../services/vendor_api.dart';
import 'map_picker_screen.dart';
import 'vendor_login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VendorProfileScreen extends StatefulWidget {
  final Vendor vendor;
  const VendorProfileScreen({super.key, required this.vendor});

  @override
  State<VendorProfileScreen> createState() => _VendorProfileScreenState();
}

class _VendorProfileScreenState extends State<VendorProfileScreen> {
  late Vendor _vendor;
  bool _available = true;
  bool _checkedIn = false;
  bool _availabilityUpdating = false;
  final TextEditingController _locController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _vendor = widget.vendor;
    _available = _vendor.available ?? true;
    if (_vendor.latitude != null && _vendor.longitude != null) {
      _locController.text = '${_vendor.latitude}, ${_vendor.longitude}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Vendor App'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.clear();
                if (!mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const VendorLoginScreen()),
                  (route) => false,
                );
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Map'),
              Tab(text: 'Profile'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Map tab: allow updating location
            SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Avatar
                  const SizedBox(height: 8),
                  CircleAvatar(
                    radius: 48,
                    child: const Icon(Icons.person, size: 48),
                  ),
                  const SizedBox(height: 12),

                  // Availability toggle + colored indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Switch(
                        value: _available,
                        onChanged: _availabilityUpdating
                            ? null
                            : (v) async {
                                // persist availability change
                                final messenger = ScaffoldMessenger.of(context);
                                if (_vendor.id == null) {
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text('Vendor id missing'),
                                    ),
                                  );
                                  return;
                                }
                                if (mounted) {
                                  setState(() => _availabilityUpdating = true);
                                }
                                try {
                                  final updated = await updateVendor(
                                    _vendor.id!,
                                    {'available': v},
                                  );
                                  if (!mounted) {
                                    return;
                                  }
                                  setState(() {
                                    _vendor = updated;
                                    _available = updated.available ?? v;
                                  });
                                } catch (e) {
                                  // use captured messenger to avoid BuildContext after await
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text('Update failed: $e'),
                                    ),
                                  );
                                } finally {
                                  if (mounted) {
                                    setState(
                                      () => _availabilityUpdating = false,
                                    );
                                  }
                                }
                              },
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _available ? Colors.green : Colors.red,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _available ? 'Available' : 'Not available',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  // Set Status card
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
                          TextField(
                            controller: _locController,
                            decoration: InputDecoration(
                              hintText: _vendor.latitude != null
                                  ? '${_vendor.latitude}, ${_vendor.longitude}'
                                  : 'Current Location',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _checkedIn
                                      ? null
                                      : () async {
                                          // check-in: pick current location and mark checked in
                                          final picked =
                                              await Navigator.push<LatLng?>(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      const MapPickerScreen(),
                                                ),
                                              );
                                          if (picked == null) return;
                                          setState(() => _checkedIn = true);
                                          final updated = await updateVendor(
                                            _vendor.id ?? '',
                                            {
                                              'latitude': picked.latitude,
                                              'longitude': picked.longitude,
                                              'available': true,
                                            },
                                          );
                                          if (!mounted) return;
                                          setState(() => _vendor = updated);
                                        },
                                  child: const Text('Check-in'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: !_checkedIn
                                      ? null
                                      : () async {
                                          // check-out: mark not available
                                          setState(() => _checkedIn = false);
                                          await updateVendor(_vendor.id ?? '', {
                                            'available': false,
                                          });
                                          setState(
                                            () => _vendor = _vendor.copyWith(
                                              available: false,
                                            ),
                                          );
                                        },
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
                  ListTile(
                    title: const Text('Menu'),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Menu'),
                        content: const Text('Page not ready yet'),
                        actions: [
                          TextButton(onPressed: null, child: const Text('OK')),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Profile tab: vendor details
            VendorDetailsScreen(vendor: _vendor),
          ],
        ),
      ),
    );
  }
}
