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

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MeowtopiaNativeShare") {
      let channel = FlutterMethodChannel(
        name: "meowtopia/native_share",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        guard let args = call.arguments as? [String: Any] else {
          result(false)
          return
        }

        var items: [Any] = []
        if call.method == "shareImage" {
          guard let filePath = args["filePath"] as? String else {
            result(false)
            return
          }
          let text = args["text"] as? String ?? ""
          if let image = UIImage(contentsOfFile: filePath) {
            items.append(image)
          } else {
            items.append(URL(fileURLWithPath: filePath))
          }
          if !text.isEmpty {
            items.append(text)
          }
        } else if call.method == "shareText" {
          guard let text = args["text"] as? String, !text.isEmpty else {
            result(false)
            return
          }
          items.append(text)
        } else {
          result(FlutterMethodNotImplemented)
          return
        }

        DispatchQueue.main.async {
          let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
          if let rootVC = UIApplication.shared.connectedScenes
              .compactMap({ $0 as? UIWindowScene })
              .flatMap({ $0.windows })
              .first(where: { $0.isKeyWindow })?.rootViewController {
            if let popover = controller.popoverPresentationController {
              popover.sourceView = rootVC.view
              popover.sourceRect = CGRect(
                x: rootVC.view.bounds.midX,
                y: rootVC.view.bounds.midY,
                width: 0,
                height: 0
              )
              popover.permittedArrowDirections = []
            }
            rootVC.present(controller, animated: true, completion: nil)
            result(true)
          } else {
            result(false)
          }
        }
      }
    }
  }
}
