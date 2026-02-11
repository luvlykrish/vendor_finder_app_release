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
  List<Vendor> _paginatedVendors = [];

  final TextEditingController _searchController = TextEditingController();
  String _searchType = "Name"; // "Name" or "Phone"

  // Pagination
  int _currentPage = 1;
  final int _itemsPerPage = 20;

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
      _currentPage = 1;
      _updatePaginatedVendors();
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
      _currentPage = 1; // Reset to first page when filtering
      _updatePaginatedVendors();
    });
  }

  void _updatePaginatedVendors() {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = (startIndex + _itemsPerPage).clamp(
      0,
      _filteredVendors.length,
    );
    _paginatedVendors = _filteredVendors.sublist(startIndex, endIndex);
  }

  int get _totalPages => (_filteredVendors.length / _itemsPerPage).ceil();

  void _goToPage(int page) {
    setState(() {
      _currentPage = page.clamp(1, _totalPages);
      _updatePaginatedVendors();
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
                  // 🔍 Modern Search Filter Card
                  Card(
                    elevation: 4,
                    shadowColor: Colors.orange.withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Filter Header
                          Row(
                            children: [
                              Icon(
                                Icons.filter_list_rounded,
                                color: Colors.orange.shade700,
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Filter Vendors',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${_filteredVendors.length} found',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Search Type Selector (Chips)
                          Row(
                            children: [
                              Text(
                                'Search by:',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Wrap(
                                  spacing: 8,
                                  children: [
                                    ChoiceChip(
                                      label: const Text('Name'),
                                      selected: _searchType == 'Name',
                                      onSelected: (selected) {
                                        if (selected) {
                                          setState(() => _searchType = 'Name');
                                          _filterVendors(
                                            _searchController.text,
                                          );
                                        }
                                      },
                                      selectedColor: Colors.orange.shade400,
                                      labelStyle: TextStyle(
                                        color: _searchType == 'Name'
                                            ? Colors.white
                                            : Colors.grey.shade700,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      avatar: _searchType == 'Name'
                                          ? const Icon(
                                              Icons.person_outline,
                                              size: 18,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                    ChoiceChip(
                                      label: const Text('Phone'),
                                      selected: _searchType == 'Phone',
                                      onSelected: (selected) {
                                        if (selected) {
                                          setState(() => _searchType = 'Phone');
                                          _filterVendors(
                                            _searchController.text,
                                          );
                                        }
                                      },
                                      selectedColor: Colors.orange.shade400,
                                      labelStyle: TextStyle(
                                        color: _searchType == 'Phone'
                                            ? Colors.white
                                            : Colors.grey.shade700,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      avatar: _searchType == 'Phone'
                                          ? const Icon(
                                              Icons.phone_outlined,
                                              size: 18,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Search TextField
                          TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: _searchType == 'Name'
                                  ? 'Enter vendor name...'
                                  : 'Enter phone number...',
                              hintStyle: TextStyle(color: Colors.grey.shade400),
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                color: Colors.orange.shade600,
                              ),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: Icon(
                                        Icons.clear_rounded,
                                        color: Colors.grey.shade600,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        _filterVendors('');
                                        setState(() {});
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.orange.shade400,
                                  width: 2,
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              _filterVendors(value);
                              setState(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 🧾 Vendor List
                  Expanded(
                    child: _filteredVendors.isEmpty
                        ? const Center(child: Text('No vendors found'))
                        : ListView.separated(
                            itemCount: _paginatedVendors.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, idx) {
                              final v = _paginatedVendors[idx];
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
                                                            isVendor: false,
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
                                                        isVendor: false,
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

                  // Pagination Controls
                  if (_filteredVendors.isNotEmpty && _totalPages > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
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
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Previous button
                          IconButton(
                            icon: const Icon(Icons.chevron_left),
                            onPressed: _currentPage > 1
                                ? () => _goToPage(_currentPage - 1)
                                : null,
                            color: Colors.orange,
                            disabledColor: Colors.grey.shade300,
                          ),

                          const SizedBox(width: 8),

                          // Page numbers
                          ..._buildPageNumbers(),

                          const SizedBox(width: 8),

                          // Next button
                          IconButton(
                            icon: const Icon(Icons.chevron_right),
                            onPressed: _currentPage < _totalPages
                                ? () => _goToPage(_currentPage + 1)
                                : null,
                            color: Colors.orange,
                            disabledColor: Colors.grey.shade300,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  List<Widget> _buildPageNumbers() {
    List<Widget> pages = [];

    // Show max 5 page numbers
    int start = (_currentPage - 2).clamp(1, _totalPages);
    int end = (start + 4).clamp(1, _totalPages);

    // Adjust start if end is at max
    if (end == _totalPages && _totalPages > 5) {
      start = (end - 4).clamp(1, _totalPages);
    }

    // First page with ellipsis
    if (start > 1) {
      pages.add(_buildPageButton(1));
      if (start > 2) {
        pages.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('...', style: TextStyle(color: Colors.grey.shade600)),
          ),
        );
      }
    }

    // Page numbers
    for (int i = start; i <= end; i++) {
      pages.add(_buildPageButton(i));
    }

    // Last page with ellipsis
    if (end < _totalPages) {
      if (end < _totalPages - 1) {
        pages.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('...', style: TextStyle(color: Colors.grey.shade600)),
          ),
        );
      }
      pages.add(_buildPageButton(_totalPages));
    }

    return pages;
  }

  Widget _buildPageButton(int page) {
    final isCurrentPage = page == _currentPage;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: () => _goToPage(page),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isCurrentPage ? Colors.orange : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isCurrentPage ? Colors.orange : Colors.grey.shade300,
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            '$page',
            style: TextStyle(
              color: isCurrentPage ? Colors.white : Colors.grey.shade700,
              fontWeight: isCurrentPage ? FontWeight.bold : FontWeight.normal,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}
