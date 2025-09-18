import 'package:flutter/material.dart';
import '../models/vendor.dart';
import '../services/vendor_api.dart';
import 'vendor_details_screen.dart';
import 'user_type_selection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VendorsListScreen extends StatefulWidget {
  final bool adminView;
  const VendorsListScreen({super.key, this.adminView = false});

  @override
  State<VendorsListScreen> createState() => _VendorsListScreenState();
}

class _VendorsListScreenState extends State<VendorsListScreen> {
  bool _loading = false;
  String? _error;
  List<Vendor> _vendors = [];

  @override
  void initState() {
    super.initState();
    _loadVendors();
  }

  Future<void> _loadVendors() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (widget.adminView) {
        _vendors = await getAllVendors();
      } else {
        _vendors = await getAvailableVendors();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registered Vendors'),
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
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              )
            : _vendors.isEmpty
            ? const Center(child: Text('No vendors found'))
            : ListView.separated(
                itemCount: _vendors.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, idx) {
                  final v = _vendors[idx];
                  return ListTile(
                    title: Text(v.name),
                    subtitle: Text('${v.category} • ${v.phone}'),
                    trailing: widget.adminView
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                child: const Text('Edit'),
                                onPressed: () async {
                                  final res = await Navigator.of(context)
                                      .push<bool?>(
                                        MaterialPageRoute(
                                          builder: (_) => VendorDetailsScreen(
                                            vendor: v,
                                            isAdmin: true,
                                            showLogout: true,
                                          ),
                                        ),
                                      );
                                  if (res == true) _loadVendors();
                                },
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                child: const Text(
                                  'Delete',
                                  style: TextStyle(color: Colors.red),
                                ),
                                onPressed: () async {
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  final confirm = await showDialog<bool?>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Delete vendor?'),
                                      content: const Text(
                                        'This will remove the vendor from the database.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(false),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(true),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm != true) return;
                                  try {
                                    await deleteVendor(v.id ?? '');
                                    messenger.showSnackBar(
                                      const SnackBar(
                                        content: Text('Vendor deleted'),
                                      ),
                                    );
                                    _loadVendors();
                                  } catch (e) {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text('Delete failed: $e'),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          )
                        : TextButton(
                            child: const Text('Details'),
                            onPressed: () async {
                              final res = await Navigator.of(context)
                                  .push<bool?>(
                                    MaterialPageRoute(
                                      builder: (_) => VendorDetailsScreen(
                                        vendor: v,
                                        isAdmin: widget.adminView,
                                        showLogout: true,
                                      ),
                                    ),
                                  );
                              if (res == true) {
                                // vendor was deleted, refresh list
                                _loadVendors();
                              }
                            },
                          ),
                  );
                },
              ),
      ),
    );
  }
}
