import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Web not configured');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Platform not supported');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBaEB3x1VXrZ157uKJochLkUt0e6BKwh5g',
    appId: 'com.example.vendor_finder_app',
    messagingSenderId: '1:943871096060:android:099fc00582ce028bc09379',
    projectId: 'vendor-finder-25fe7',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDP9DGGEplb0xJn3m1vCyFIScPOL-vFXzo',
    appId: 'com.example.vendorFinderApp',
    messagingSenderId: '1:943871096060:ios:1e7657eed3027739c09379',
    projectId: 'vendor-finder-25fe7',
    iosBundleId: 'com.example.vendorFinderApp',
  );
}
