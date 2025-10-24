import 'package:flutter/material.dart';
import 'package:lomoven/helpers/session_helper.dart';
import '../models/vendor.dart';
import '../services/vendor_api.dart';
import 'vendor_details_screen.dart';
import 'user_type_selection_page.dart';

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
  List<Vendor> _filteredVendors = [];

  final TextEditingController _searchController = TextEditingController();
  String _searchType = "Name"; // "Name" or "Phone"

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
      _filteredVendors = List.from(_vendors);
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _filterVendors(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredVendors = List.from(_vendors);
      } else {
        _filteredVendors = _vendors.where((v) {
          if (_searchType == "Name") {
            return v.name.toLowerCase().contains(query.toLowerCase());
          } else {
            return v.phone.contains(query);
          }
        }).toList();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
              SessionHelper.clearSession();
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
            : Column(
                children: [
                  // 🔍 Search Row
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          initialValue: _searchType,
                          decoration: const InputDecoration(
                            labelText: 'Search by',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 10,
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: "Name",
                              child: Text("Name"),
                            ),
                            DropdownMenuItem(
                              value: "Phone",
                              child: Text("Phone"),
                            ),
                          ],
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() => _searchType = val);
                            _filterVendors(_searchController.text);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 4,
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            labelText: 'Enter $_searchType',
                            border: const OutlineInputBorder(),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _searchController.clear();
                                      _filterVendors('');
                                    },
                                  )
                                : null,
                          ),
                          onChanged: _filterVendors,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // 🧾 Vendor List
                  Expanded(
                    child: _filteredVendors.isEmpty
                        ? const Center(child: Text('No vendors found'))
                        : ListView.separated(
                            itemCount: _filteredVendors.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, idx) {
                              final v = _filteredVendors[idx];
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
                                              final res =
                                                  await Navigator.of(
                                                    context,
                                                  ).push<bool?>(
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          VendorDetailsScreen(
                                                            vendor: v,
                                                            showLogout: true,
                                                            fromAdminList:
                                                                widget
                                                                    .adminView,
                                                          ),
                                                    ),
                                                  );
                                              if (res == true) {
                                                _loadVendors();
                                              }
                                            },
                                          ),
                                          const SizedBox(width: 8),
                                          TextButton(
                                            child: const Text(
                                              'Delete',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                            onPressed: () async {
                                              final confirm = await showDialog<bool?>(
                                                context: context,
                                                builder: (ctx) => AlertDialog(
                                                  title: const Text(
                                                    'Delete vendor?',
                                                  ),
                                                  content: const Text(
                                                    'This will remove the vendor from the database.',
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(
                                                            ctx,
                                                          ).pop(false),
                                                      child: const Text(
                                                        'Cancel',
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(
                                                            ctx,
                                                          ).pop(true),
                                                      child: const Text(
                                                        'Delete',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                              if (confirm != true) return;
                                              try {
                                                await deleteVendor(v.id ?? '');
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Vendor deleted',
                                                    ),
                                                  ),
                                                );
                                                _loadVendors();
                                              } catch (e) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Delete failed: $e',
                                                    ),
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
                                          final res =
                                              await Navigator.of(
                                                context,
                                              ).push<bool?>(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      VendorDetailsScreen(
                                                        vendor: v,
                                                        showLogout: true,
                                                      ),
                                                ),
                                              );
                                          if (res == true) _loadVendors();
                                        },
                                      ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
