import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/vendor.dart';
import 'vendor_details_screen.dart';
import '../services/vendor_api.dart';
import 'map_picker_screen.dart';
import 'user_type_selection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VendorProfileScreen extends StatefulWidget {
  final Vendor vendor;
  const VendorProfileScreen({super.key, required this.vendor});

  @override
  State<VendorProfileScreen> createState() => _VendorProfileScreenState();
}

class _VendorProfileScreenState extends State<VendorProfileScreen>
    with SingleTickerProviderStateMixin {
  late Vendor _vendor;
  bool _available = true;
  bool _checkedIn = false;
  bool _availabilityUpdating = false;
  bool _homeDelivery = false;
  bool _homeDeliveryUpdating = false;
  final TextEditingController _locController = TextEditingController();
  late TabController _tabController;
  @override
  void initState() {
    super.initState();
    _vendor = widget.vendor;
    _available = _vendor.available ?? true;
    _homeDelivery = _vendor.homeDelivery ?? false;
    if (_vendor.latitude != null && _vendor.longitude != null) {
      _locController.text = '${_vendor.latitude}, ${_vendor.longitude}';
    }
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(() {
        setState(() {}); // Rebuild to update tab colors
      });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Build a whatsapp URL (wa.me) from the vendor phone and a friendly message.
  /// This normalizes the phone number to digits only and prefixes '91' if it looks like a 10-digit local Indian number.
  Future<void> _openWhatsAppCatalogue() async {
    final rawPhone = _vendor.phone;
    final digitsOnly = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');

    if (digitsOnly.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vendor phone number is not available')),
      );
      return;
    }

    String fullPhone = digitsOnly;
    // If it looks like a 10-digit local Indian number, add the '91' country code.
    if (digitsOnly.length == 10) {
      fullPhone = '91$digitsOnly';
    } else if (digitsOnly.length == 11 && digitsOnly.startsWith('0')) {
      // 0XXXXXXXXXX -> remove leading 0 and prefix 91
      fullPhone = '91${digitsOnly.substring(1)}';
    }
    // If it already starts with country code (e.g., 91...), leave as-is.

    final business = _vendor.businessName?.trim().isNotEmpty == true
        ? _vendor.businessName!
        : _vendor.name;

    final message =
        'Hi ${business.isNotEmpty ? business : ''}, I would like to see your catalogue';
    final encoded = Uri.encodeComponent(message);

    final uri = Uri.parse('https://wa.me/c/$fullPhone?text=$encoded');

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('WhatsApp is not available on this device'),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not open WhatsApp: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Vendor Profile'),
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
          bottom: const TabBar(
            tabs: [
              Tab(
                child: Text('Map', style: TextStyle(color: Colors.brown)),
              ),
              Tab(
                child: Text('Profile', style: TextStyle(color: Colors.brown)),
              ),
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
                  const SizedBox(height: 8),
                  CircleAvatar(
                    radius: 48,
                    child: const Icon(Icons.person, size: 48),
                  ),
                  const SizedBox(height: 12),

                  // ✅ Combined Available + Home Delivery card row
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
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Available toggle
                          Row(
                            children: [
                              Switch(
                                value: _available,
                                onChanged: _availabilityUpdating
                                    ? null
                                    : (v) async {
                                        final messenger = ScaffoldMessenger.of(
                                          context,
                                        );
                                        if (_vendor.id == null) {
                                          messenger.showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Vendor id missing',
                                              ),
                                            ),
                                          );
                                          return;
                                        }
                                        if (mounted) {
                                          setState(
                                            () => _availabilityUpdating = true,
                                          );
                                        }
                                        try {
                                          final updated = await updateVendor(
                                            _vendor.id!,
                                            {'available': v},
                                          );
                                          if (!mounted) return;
                                          setState(() {
                                            _vendor = updated;
                                            _available = updated.available ?? v;
                                          });
                                        } catch (e) {
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Update failed: $e',
                                              ),
                                            ),
                                          );
                                        } finally {
                                          if (mounted) {
                                            setState(
                                              () =>
                                                  _availabilityUpdating = false,
                                            );
                                          }
                                        }
                                      },
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _available ? "Available" : "Not Available",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _available ? Colors.green : Colors.red,
                                ),
                              ),
                            ],
                          ),

                          // Home Delivery toggle
                          Row(
                            children: [
                              Switch(
                                value: _homeDelivery,
                                onChanged: _homeDeliveryUpdating
                                    ? null
                                    : (v) async {
                                        final messenger = ScaffoldMessenger.of(
                                          context,
                                        );
                                        if (_vendor.id == null) {
                                          messenger.showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Vendor id missing',
                                              ),
                                            ),
                                          );
                                          return;
                                        }
                                        if (mounted) {
                                          setState(
                                            () => _homeDeliveryUpdating = true,
                                          );
                                        }
                                        try {
                                          final updated = await updateVendor(
                                            _vendor.id!,
                                            {'homeDelivery': v},
                                          );
                                          if (!mounted) return;
                                          setState(() {
                                            _vendor = updated;
                                            _homeDelivery =
                                                updated.homeDelivery ?? v;
                                          });
                                        } catch (e) {
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Update failed: $e',
                                              ),
                                            ),
                                          );
                                        } finally {
                                          if (mounted) {
                                            setState(
                                              () =>
                                                  _homeDeliveryUpdating = false,
                                            );
                                          }
                                        }
                                      },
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
                    ),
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
                    onTap: _openWhatsAppCatalogue,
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
