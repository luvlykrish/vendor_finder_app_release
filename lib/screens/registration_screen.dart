import 'package:flutter/material.dart';
import '../models/vendor.dart';
import '../models/category.dart';
import '../services/vendor_api.dart';
import '../helpers/session_helper.dart';
import 'map_picker_screen.dart';
import 'vendors_list_screen.dart';
import 'vendor_details_screen.dart';
import 'user_type_selection_page.dart';

class RegistrationScreen extends StatefulWidget {
  final String? initialPhone;
  final String? userType; // optional default selection

  const RegistrationScreen({super.key, this.initialPhone, this.userType});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _countryController = TextEditingController(text: '+91');
  final _otpController = TextEditingController();
  final _businessController = TextEditingController();

  Category? _selectedCategory;
  final List<Category> _categories = Category.predefined()
      .where((c) => c.id != null) // Exclude 'Any' option
      .toList();

  bool _isLoading = false;
  bool _agreed = false;
  bool _otpSent = false;
  double? _latitude;
  double? _longitude;
  // 🔑 NEW: user type selector
  String _selectedUserType = 'customer';

  static const List<String> _userTypes = ['customer', 'vendor'];

  @override
  void initState() {
    super.initState();
    if (widget.initialPhone?.isNotEmpty ?? false) {
      _phoneController.text = widget.initialPhone!;
    }
    if (widget.userType != null &&
        _userTypes.contains(widget.userType!.toLowerCase())) {
      _selectedUserType = widget.userType!.toLowerCase();
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate() ||
        _latitude == null ||
        _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields and pick location'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final vendor = Vendor(
      name: _nameController.text.trim(),
      businessName:
          _selectedUserType == "vendor" &&
              _businessController.text.trim().isNotEmpty
          ? _businessController.text.trim()
          : null,
      category: _selectedUserType == "vendor"
          ? _selectedCategory?.id ?? "other"
          : "N/A",
      phone: _phoneController.text.trim(),
      latitude: _latitude!,
      longitude: _longitude!,
      available: true,
      vendorType: _selectedUserType, // ✅ store vendorType
    );

    try {
      final created = await registerVendor(vendor);
      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => VendorDetailsScreen(
            vendor: created,
            isVendor: false,
            showLogout: true,
          ),
        ),
      );

      _nameController.clear();
      _businessController.clear();
      _phoneController.clear();
      setState(() {
        _longitude = null;
        _latitude = null;
        _selectedCategory = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Register failed: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickLocation() async {
    final Map<String, double>? result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MapPickerScreen()),
    );

    if (result != null) {
      setState(() {
        _latitude = result["latitude"];
        _longitude = result["longitude"];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVendor = _selectedUserType == "vendor";

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registration'),
        actions: [
          if (isVendor)
            IconButton(
              icon: const Icon(Icons.list),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const VendorsListScreen()),
              ),
            ),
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
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // 🔑 User Type Dropdown
              DropdownButtonFormField<String>(
                initialValue: _selectedUserType,
                decoration: const InputDecoration(labelText: 'Register as'),
                items: _userTypes
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(type[0].toUpperCase() + type.substring(1)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedUserType = value);
                  }
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: isVendor ? 'Vendor Name' : 'Customer Name',
                ),
                validator: (v) => v == null || v.isEmpty ? 'Enter name' : null,
              ),

              // Phone + OTP
              Row(
                children: [
                  SizedBox(
                    width: 90,
                    child: TextFormField(
                      controller: _countryController,
                      decoration: const InputDecoration(labelText: '+91'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number',
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Enter phone' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      setState(() => _otpSent = true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('OTP sent (simulated)')),
                      );
                    },
                    child: const Text('Send OTP'),
                  ),
                ],
              ),
              if (_otpSent)
                TextFormField(
                  controller: _otpController,
                  decoration: const InputDecoration(
                    labelText: 'OTP Verification',
                  ),
                ),

              const SizedBox(height: 12),

              // Vendor-only fields
              if (isVendor) ...[
                TextFormField(
                  controller: _businessController,
                  decoration: const InputDecoration(labelText: 'Business Name'),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Enter business name' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Category>(
                  decoration: const InputDecoration(labelText: 'Category'),
                  initialValue: _selectedCategory,
                  items: _categories
                      .map(
                        (cat) => DropdownMenuItem<Category>(
                          value: cat,
                          child: Text(cat.name),
                        ),
                      )
                      .toList(),
                  onChanged: (Category? newValue) {
                    setState(() {
                      _selectedCategory = newValue;
                    });
                  },
                  validator: (v) =>
                      v == null ? 'Please select a category' : null,
                ),
              ],

              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _isLoading ? null : _pickLocation,
                child: Text(
                  (_latitude == null || _longitude == null)
                      ? 'Pick Location'
                      : 'Location: $_latitude, $_longitude',
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Checkbox(
                    value: _agreed,
                    onChanged: (v) => setState(() => _agreed = v ?? false),
                  ),
                  const Expanded(
                    child: Text('I agree to the Terms & Conditions'),
                  ),
                ],
              ),

              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: (!_agreed || _isLoading) ? null : _register,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _selectedUserType == 'vendor'
                            ? 'Register Vendor'
                            : 'Register Customer',
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
