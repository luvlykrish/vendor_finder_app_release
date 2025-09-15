import UIKit
import Flutter
import GoogleMaps

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? // ✅ Updated here
  ) -> Bool {
    GMSServices.provideAPIKey("AIzaSyDP9DGGEplb0xJn3m1vCyFIScPOL-vFXzo")
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
