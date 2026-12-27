import Flutter
import LocalAuthentication
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // so that a reminder also shows while the app is open
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guardPhone(engineBridge.applicationRegistrar.messenger())
    // lib/infra/awake.dart: the screen stays on in cook mode
    FlutterMethodChannel(name: "pathya/awake", binaryMessenger: engineBridge.applicationRegistrar.messenger())
      .setMethodCallHandler { call, answer in
        UIApplication.shared.isIdleTimerDisabled = call.arguments as? Bool ?? false
        answer(nil)
      }
    // lib/infra/opener.dart: only web pages, and only over https
    FlutterMethodChannel(name: "pathya/opener", binaryMessenger: engineBridge.applicationRegistrar.messenger())
      .setMethodCallHandler { call, answer in
        guard call.method == "open", let written = call.arguments as? String, let address = URL(string: written), address.scheme == "https" else {
          return answer(false)
        }
        UIApplication.shared.open(address) { answer($0) }
      }
  }
}

/// lib/infra/guard.dart: whether the phone still protects what lies on it, and its own question for the face, the finger or the code.
private func guardPhone(_ messenger: FlutterBinaryMessenger) {
  FlutterMethodChannel(name: "pathya/guard", binaryMessenger: messenger).setMethodCallHandler { call, answer in
    switch call.method {
    case "look":
      answer(phoneState())
    case "canAsk":
      answer(LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil))
    case "ask":
      LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: call.arguments as? String ?? "Pathya") { isOwner, _ in
        DispatchQueue.main.async { answer(isOwner) }
      }
    default:
      answer(FlutterMethodNotImplemented)
    }
  }
}

/// Made to be a hint, not a proof: whoever opened the phone can also hide it.
private func phoneState() -> String {
  #if targetEnvironment(simulator)
    return "emulator"
  #else
    let left = ["/Applications/Cydia.app", "/Applications/Sileo.app", "/Applications/Zebra.app", "/var/jb", "/private/var/lib/apt", "/usr/sbin/sshd", "/Library/MobileSubstrate"]
    if left.contains(where: FileManager.default.fileExists) { return "opened" }
    // an app of a sound phone cannot write outside its own folder
    let outside = "/private/pathya-\(UUID().uuidString)"
    guard FileManager.default.createFile(atPath: outside, contents: nil) else { return "sound" }
    try? FileManager.default.removeItem(atPath: outside)
    return "opened"
  #endif
}
