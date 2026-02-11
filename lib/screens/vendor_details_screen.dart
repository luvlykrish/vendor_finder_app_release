import 'package:flutter/material.dart';
import 'package:lomoven/helpers/session_helper.dart';
import '../models/vendor.dart';
import '../services/vendor_api.dart';
import '../helpers/whatsapp_helper.dart';
import 'user_type_selection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class VendorDetailsScreen extends StatefulWidget {
  final Vendor vendor;
  final bool isVendor;
  final bool showLogout;
  final bool fromAdminList;
  const VendorDetailsScreen({
    super.key,
    required this.vendor,
    this.isVendor = true,
    this.showLogout = false,
    this.fromAdminList = false,
  });

  @override
  State<VendorDetailsScreen> createState() => _VendorDetailsScreenState();
}

class _VendorDetailsScreenState extends State<VendorDetailsScreen> {
  bool isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAdmin();
  }

  Future<void> _checkAdmin() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedInPhone = prefs.getString("phone")?.trim() ?? "";
    final userType = prefs.getString("userType")?.toLowerCase().trim() ?? "";

    bool canEdit = false;

    // Admin always editable
    if (userType == "admin") {
      canEdit = true;
    }
    // Vendor can edit their own profile
    else if (widget.vendor.phone.trim() == loggedInPhone) {
      canEdit = true;
    }

    if (mounted) {
      setState(() => isAdmin = canEdit);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendor = widget.vendor;

    return Scaffold(
      appBar: (widget.isVendor)
          ? null // hide AppBar when vendor views their own profile
          : AppBar(
              title: const Text('Vendor Details'),
              actions: widget.showLogout
                  ? [
                      IconButton(
                        icon: const Icon(Icons.logout),
                        onPressed: () async {
                          await SessionHelper.clearSession();
                          if (!context.mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const UserTypeSelectionPage(),
                            ),
                            (route) => false,
                          );
                        },
                      ),
                    ]
                  : null,
            ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Top Profile Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.orange.shade100,
                      backgroundImage:
                          vendor.photoUrl != null && vendor.photoUrl!.isNotEmpty
                          ? MemoryImage(
                              base64Decode(vendor.photoUrl!.split(',')[1]),
                            )
                          : null,
                      child: vendor.photoUrl == null || vendor.photoUrl!.isEmpty
                          ? const Icon(
                              Icons.store,
                              size: 40,
                              color: Colors.orange,
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      vendor.businessName ?? vendor.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      vendor.category,
                      style: const TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Chip(
                      label: Text(
                        vendor.available == true ? "Available" : "Unavailable",
                        style: const TextStyle(color: Colors.white),
                      ),
                      backgroundColor: vendor.available == true
                          ? Colors.green
                          : Colors.red,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Details Section
            _detailTile(Icons.person, "Owner", vendor.name),
            _detailTile(Icons.phone, "Phone", vendor.phone),
            _detailTile(Icons.business, "Business", vendor.businessName ?? "—"),
            _detailTile(
              Icons.location_on,
              "Latitude",
              vendor.latitude?.toString() ?? "—",
            ),
            _detailTile(
              Icons.location_on,
              "Longitude",
              vendor.longitude?.toString() ?? "—",
            ),

            const SizedBox(height: 20),

            // WhatsApp button (for customers only)
            if (!isAdmin && !widget.isVendor)
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await WhatsAppHelper.launchWhatsApp(
                      context,
                      vendor.phone,
                      vendor.businessName ?? vendor.name,
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to open WhatsApp: $e')),
                    );
                  }
                },
                icon: const Icon(Icons.chat),
                label: const Text("Chat on WhatsApp"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
            const SizedBox(height: 20),

            // Admin controls
            if (isAdmin) _buildAdminActions(context, vendor),
          ],
        ),
      ),
    );
  }

  Widget _detailTile(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(value, style: const TextStyle(fontSize: 16)),
    );
  }

  Widget _buildAdminActions(BuildContext context, Vendor vendor) {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    return Column(
      children: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            minimumSize: const Size(double.infinity, 48),
          ),
          onPressed: () async {
            final nameCtrl = TextEditingController(text: vendor.name);
            final businessCtrl = TextEditingController(
              text: vendor.businessName ?? '',
            );
            final categoryCtrl = TextEditingController(text: vendor.category);

            final confirm = await showDialog<bool?>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Edit Vendor'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Name'),
                    ),
                    TextField(
                      controller: businessCtrl,
                      decoration: const InputDecoration(labelText: 'Business'),
                    ),
                    TextField(
                      controller: categoryCtrl,
                      decoration: const InputDecoration(labelText: 'Category'),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Save'),
                  ),
                ],
              ),
            );

            if (confirm != true) return;

            try {
              final updated = await updateVendor(vendor.id ?? '', {
                'name': nameCtrl.text.trim(),
                'businessName': businessCtrl.text.trim(),
                'category': categoryCtrl.text.trim(),
              });
              if (!navigator.mounted) return;
              navigator.pop(false);
              navigator.push(
                MaterialPageRoute(
                  builder: (_) => VendorDetailsScreen(
                    vendor: updated,
                    isVendor: false,
                    showLogout: true,
                  ),
                ),
              );
            } catch (e) {
              messenger.showSnackBar(
                SnackBar(content: Text('Update failed: $e')),
              );
            }
          },
          child: const Text("Edit Vendor"),
        ),
        const SizedBox(height: 10),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            minimumSize: const Size(double.infinity, 48),
          ),
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Delete vendor?'),
                content: const Text(
                  'This will remove the vendor from database.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            );
            if (confirm != true) return;

            try {
              await deleteVendor(vendor.id ?? '');
              if (!navigator.mounted) return;
              navigator.pop(true);
            } catch (e) {
              messenger.showSnackBar(
                SnackBar(content: Text('Delete failed: $e')),
              );
            }
          },
          child: const Text("Delete Vendor"),
        ),
      ],
    );
  }
}
