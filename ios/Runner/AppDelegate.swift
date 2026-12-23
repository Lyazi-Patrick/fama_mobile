import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let key = (Bundle.main.object(forInfoDictionaryKey: "GoogleMapsAPIKey") as? String)?
      .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    if !key.isEmpty && !key.hasPrefix("YOUR_") {
      GMSServices.provideAPIKey(key)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    FlutterMethodChannel(
      name: "com.fama/map_config",
      binaryMessenger: engineBridge.applicationRegistrar.messenger
    ).setMethodCallHandler { call, result in
      if call.method == "hasGoogleMapsKey" {
        let key = (Bundle.main.object(forInfoDictionaryKey: "GoogleMapsAPIKey") as? String)?
          .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        result(!key.isEmpty && !key.hasPrefix("YOUR_"))
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
