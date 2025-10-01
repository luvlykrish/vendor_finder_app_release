import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/vendor.dart';
import '../services/vendor_api.dart';
import 'user_type_selection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    final loggedInPhone = prefs.getString("phone") ?? "";
    final userType = prefs.getString("userType") ?? "";

    if (userType.toLowerCase() == "admin") {
      // Admin can always edit
      setState(() => isAdmin = true);
    } else if (userType.toLowerCase() == "vendor" &&
        loggedInPhone == widget.vendor.phone) {
      // Vendor can edit their own profile
      setState(() => isAdmin = true);
    } else {
      setState(() => isAdmin = false);
    }
  }

  // WhatsApp link
  void _openWhatsApp(String phone, String business) async {
    final formattedPhone = phone.startsWith("91")
        ? phone
        : "91$phone"; // normalize
    final Uri url = Uri.parse(
      "https://wa.me/$formattedPhone?text=Hi%20$business",
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      throw 'Could not launch $url';
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendor = widget.vendor;

    return Scaffold(
      appBar: widget.showLogout
          ? AppBar(
              title: const Text('Vendor Details'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.clear();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) => const UserTypeSelectionPage(),
                      ),
                      (route) => false,
                    );
                  },
                ),
              ],
            )
          : null,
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
                    const CircleAvatar(
                      radius: 40,
                      child: Icon(Icons.store, size: 40),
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
                onPressed: () =>
                    _openWhatsApp(vendor.phone, vendor.businessName ?? ""),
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
