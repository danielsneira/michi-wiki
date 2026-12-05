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

    // The one native bridge of the app: the device power-save state.
    let powerSaveChannel = FlutterMethodChannel(
      name: "com.danielsneira/michi_wiki",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    powerSaveChannel.setMethodCallHandler { call, result in
      guard call.method == "isPowerSaveMode" else {
        result(FlutterMethodNotImplemented)
        return
      }
      // ProcessInfo is cheap but the answer is read on the main thread, where
      // the engine delivers the call, so the result is never sent late.
      if Thread.isMainThread {
        result(ProcessInfo.processInfo.isLowPowerModeEnabled)
      } else {
        DispatchQueue.main.async {
          result(ProcessInfo.processInfo.isLowPowerModeEnabled)
        }
      }
    }
  }
}
