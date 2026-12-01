import Flutter
import UIKit
import ActivityKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var previousRest: Task<Void, Never>?
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      FlutterMethodChannel(name: "fittin/gym-display", binaryMessenger: controller.binaryMessenger)
        .setMethodCallHandler { call, result in
          if call.method == "awake" {
            UIApplication.shared.isIdleTimerDisabled = call.arguments as? Bool ?? false
            result(nil)
          } else if call.method == "clipFrameRate" {
            guard let args = call.arguments as? [String: Any], let id = args["id"] as? String,
                  id.range(of: "^[0-9a-f]{64}$", options: .regularExpression) != nil,
                  let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            else { result(nil); return }
            let url = base.appendingPathComponent("set-clips").appendingPathComponent(id + ".mp4")
            DispatchQueue.global(qos: .utility).async {
              let rate = AVURLAsset(url: url).tracks(withMediaType: .video).first?.nominalFrameRate
              DispatchQueue.main.async { result(rate.map(Double.init)) }
            }
          } else if call.method == "rest" {
            if #available(iOS 16.2, *), let args = call.arguments as? [String: Any] {
              let deadline = (args["until"] as? NSNumber)?.doubleValue ?? 0
              let label = args["title"] as? String ?? "Fittin"
              let predecessor = self.previousRest
              self.previousRest = Task { @MainActor in
                await predecessor?.value
                let end = Date(timeIntervalSince1970: deadline / 1000)
                let start = Date()
                let active = Activity<RestAttributes>.activities
                if end <= start {
                  for activity in active { await activity.end(nil, dismissalPolicy: .immediate) }
                } else if ActivityAuthorizationInfo().areActivitiesEnabled {
                  let content = ActivityContent(state: RestAttributes.ContentState(start: start, end: end, label: label), staleDate: end)
                  if let current = active.first {
                    await current.update(content)
                  } else {
                    _ = try? Activity.request(attributes: RestAttributes(), content: content)
                  }
                }
              }
            }
            result(nil)
          } else if call.method == "protectClips" {
            do {
              var directory = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true).appendingPathComponent("set-clips", isDirectory: true)
              try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
              var attributes = URLResourceValues()
              attributes.isExcludedFromBackup = true
              try directory.setResourceValues(attributes)
              result(nil)
            } catch { result(FlutterError(code: "PRIVATE_STORAGE", message: "Private storage unavailable", details: nil)) }
          } else { result(FlutterMethodNotImplemented) }
        }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
