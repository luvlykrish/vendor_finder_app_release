// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'dart:io';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
// using Google Maps

class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  GoogleMapController? _mapController;
  LatLng? _picked; // keep using LatLng for returned value
  // default start position so the map appears immediately on emulator
  LatLng _startPos = const LatLng(20.5937, 78.9629);

  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lngController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<LatLng> _getDeviceLatLng() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        // user denied; suggest opening app settings
        try {
          await Geolocator.openAppSettings();
        } catch (_) {}
        throw Exception(
          'Location permission denied. Open app settings to allow.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        try {
          await Geolocator.openAppSettings();
        } catch (_) {}
        throw Exception(
          'Location permission denied forever. Open app settings to allow.',
        );
      }
    }
    if (permission == LocationPermission.deniedForever) {
      try {
        await Geolocator.openAppSettings();
      } catch (_) {}
      throw Exception(
        'Location permission denied forever. Open app settings to allow.',
      );
    }

    // Try last known position first (fast)
    final last = await Geolocator.getLastKnownPosition();
    if (last != null) return LatLng(last.latitude, last.longitude);

    // Otherwise request current position with a timeout
    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.best,
    );
    return LatLng(pos.latitude, pos.longitude);
  }

  // ...existing code...

  @override
  Widget build(BuildContext context) {
    if (Platform.isWindows) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pick Location (Windows fallback)')),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.my_location),
                label: const Text('Use current location'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    final pos = await _getDeviceLatLng();
                    if (!mounted) return;
                    _latController.text = pos.latitude.toString();
                    _lngController.text = pos.longitude.toString();
                  } catch (e) {
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(content: Text('Unable to get location: $e')),
                    );
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _latController,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Latitude'),
              ),
              TextField(
                controller: _lngController,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Longitude'),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                child: const Text('Confirm'),
                onPressed: () {
                  final lat = double.tryParse(_latController.text);
                  final lng = double.tryParse(_lngController.text);
                  if (lat == null || lng == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Enter valid coordinates')),
                    );
                    return;
                  }
                  Navigator.pop(context, LatLng(lat, lng));
                },
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick Location'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _showSearchDialog(context),
            tooltip: 'Search address',
          ),
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: () async {
              await _initLocation(retry: true);
            },
            tooltip: 'Locate me',
          ),
        ],
      ),
      body: GoogleMap(
        mapType: MapType.normal,
        initialCameraPosition: CameraPosition(target: _startPos, zoom: 14.0),
        onMapCreated: (ctrl) => _mapController = ctrl,
        onTap: (pos) => setState(() => _picked = pos),
        markers: _picked == null
            ? {}
            : {Marker(markerId: const MarkerId('picked'), position: _picked!)},
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.check),
        onPressed: () {
          if (_picked != null) {
            Navigator.pop(context, _picked);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Tap on map to pick location')),
            );
          }
        },
      ),
    );
  }

  Future<void> _showSearchDialog(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Search address'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Enter address or place'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Search'),
          ),
        ],
      ),
    );

    if (result == null || result.isEmpty) return;
    try {
      final places = await geocoding.locationFromAddress(result);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      if (places.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('No results found')),
        );
        return;
      }
      final loc = places.first;
      final target = LatLng(loc.latitude, loc.longitude);
      setState(() => _picked = target);
      // move Google Map controller to the searched location
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(target, 16));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Search failed: $e')));
    }
  }

  // try to get location with optional retry
  Future<void> _initLocation({bool retry = false}) async {
    try {
      final posFuture = _getDeviceLatLng();
      final pos = await posFuture.timeout(const Duration(seconds: 10));
      if (!mounted) return;
      setState(() {
        _startPos = pos;
        _picked = pos;
      });
      // move Google Map to current position
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(_startPos, 16));
    } catch (e) {
      if (retry) {
        // one retry after short delay
        await Future.delayed(const Duration(seconds: 2));
        try {
          final pos = await _getDeviceLatLng().timeout(
            const Duration(seconds: 8),
          );
          if (!mounted) return;
          setState(() {
            _startPos = pos;
            _picked = pos;
          });
          // move Google Map to the new position on retry
          _mapController?.animateCamera(
            CameraUpdate.newLatLngZoom(_startPos, 16),
          );
          return;
        } catch (_) {
          // fall through to fallback
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to access device location — use search or enter coords',
          ),
        ),
      );
    }
  }
}
