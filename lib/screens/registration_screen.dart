import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/vendor.dart';
import '../services/vendor_api.dart';
import 'map_picker_screen.dart';
import 'vendors_list_screen.dart';
import 'vendor_details_screen.dart';

class RegistrationScreen extends StatefulWidget {
  final String? initialPhone;
  final String userType; // "vendor" or "customer"

  const RegistrationScreen({
    super.key,
    this.initialPhone,
    required this.userType,
  });

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _countryController = TextEditingController(
    text: '+91',
  );
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _businessController = TextEditingController();
  TextEditingController? _categoryFieldController;

  LatLng? _pickedLocation;
  bool _isLoading = false;
  bool _agreed = false;
  bool _otpSent = false;

  static const List<String> _vendorCategories = [
    'Grocery',
    'Supermarket',
    'Electronics',
    'Clothing',
    'Food',
    'Pharmacy',
    'Stationery',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialPhone != null && widget.initialPhone!.isNotEmpty) {
      _phoneController.text = widget.initialPhone!;
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate() || _pickedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields and pick location'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final categoryText =
        _categoryFieldController?.text.trim().isNotEmpty == true
        ? _categoryFieldController!.text
        : _categoryController.text;

    final vendor = Vendor(
      name: _nameController.text,
      businessName:
          widget.userType == "vendor" && _businessController.text.isNotEmpty
          ? _businessController.text
          : null,
      category: widget.userType == "vendor" ? categoryText : "N/A",
      phone: _phoneController.text,
      latitude: _pickedLocation!.latitude,
      longitude: _pickedLocation!.longitude,
      available: true,
      vendorType:
          widget.userType, // ✅ store vendorType as "vendor" or "customer"
    );

    try {
      final created = await registerVendor(vendor);
      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => VendorDetailsScreen(vendor: created)),
      );

      _nameController.clear();
      _categoryController.clear();
      _businessController.clear();
      if (_categoryFieldController != null) _categoryFieldController!.clear();
      _phoneController.clear();
      setState(() => _pickedLocation = null);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Register failed: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.push<LatLng?>(
      context,
      MaterialPageRoute(builder: (_) => MapPickerScreen()),
    );
    if (picked != null) setState(() => _pickedLocation = picked);
  }

  @override
  Widget build(BuildContext context) {
    final isVendor = widget.userType == "vendor";

    return Scaffold(
      appBar: AppBar(
        title: Text(isVendor ? 'Vendor Registration' : 'Customer Registration'),
        actions: [
          if (isVendor)
            IconButton(
              icon: const Icon(Icons.list),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const VendorsListScreen()),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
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
                ),
                const SizedBox(height: 12),
                Autocomplete<String>(
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    final query = textEditingValue.text.toLowerCase();
                    if (query.isEmpty) return _vendorCategories;
                    return _vendorCategories.where(
                      (c) => c.toLowerCase().contains(query),
                    );
                  },
                  fieldViewBuilder:
                      (context, textController, focusNode, onFieldSubmitted) {
                        _categoryFieldController = textController;
                        if (_categoryController.text.isNotEmpty &&
                            textController.text.isEmpty) {
                          textController.text = _categoryController.text;
                        }
                        return TextFormField(
                          controller: textController,
                          focusNode: focusNode,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Enter category' : null,
                        );
                      },
                  onSelected: (selection) {
                    _categoryController.text = selection;
                    if (_categoryFieldController != null) {
                      _categoryFieldController!.text = selection;
                    }
                  },
                ),
              ],

              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _isLoading ? null : _pickLocation,
                child: Text(
                  _pickedLocation == null
                      ? 'Pick Location'
                      : 'Location: ${_pickedLocation!.latitude}, ${_pickedLocation!.longitude}',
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
                    : Text(isVendor ? 'Register Vendor' : 'Register Customer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
