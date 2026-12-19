import Flutter
import Security
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      FlutterMethodChannel(name: "sandri/session", binaryMessenger: controller.binaryMessenger)
        .setMethodCallHandler { call, result in
          let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Bundle.main.bundleIdentifier ?? "sandri",
            kSecAttrAccount as String: "sandri-session-v1"
          ]
          var status: OSStatus
          switch call.method {
          case "read":
            var lookup = query
            lookup[kSecReturnData as String] = true
            var item: CFTypeRef?
            status = SecItemCopyMatching(lookup as CFDictionary, &item)
            if status == errSecSuccess || status == errSecItemNotFound {
              result((item as? Data).flatMap { String(data: $0, encoding: .utf8) })
              return
            }
          case "write":
            guard let token = call.arguments as? String else {
              result(FlutterError(code: "SESSION_STORAGE", message: nil, details: nil))
              return
            }
            let value: [String: Any] = [kSecValueData as String: Data(token.utf8)]
            status = SecItemUpdate(query as CFDictionary, value as CFDictionary)
            if status == errSecItemNotFound {
              var item = query.merging(value) { _, new in new }
              item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
              status = SecItemAdd(item as CFDictionary, nil)
            }
          case "clear":
            status = SecItemDelete(query as CFDictionary)
            if status == errSecItemNotFound { status = errSecSuccess }
          default:
            result(FlutterMethodNotImplemented)
            return
          }
          if status == errSecSuccess {
            result(nil)
          } else {
            result(FlutterError(code: "SESSION_STORAGE", message: "Error de Keychain", details: status))
          }
        }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
