// SPDX-License-Identifier: MIT
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Keeps the screen on while music is open (lib/app/screen.dart). Full screen is Flutter's own there.
    FlutterMethodChannel(
      name: "app.notenwart/screen", binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "stayOn", let on = call.arguments as? Bool else {
        return result(FlutterMethodNotImplemented)
      }
      UIApplication.shared.isIdleTimerDisabled = on
      result(nil)
    }
  }
}
