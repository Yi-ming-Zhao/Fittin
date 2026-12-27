import ActivityKit
import Flutter
import UIKit

/// What a workout needs from the phone: the screen stays on, and the rest stands on the lock
/// screen.
final class SessionChannel {
  /// One after the other: an activity that is still starting cannot be changed yet.
  private var before: Task<Void, Never>?

  init(messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "fittin/session", binaryMessenger: messenger)
      .setMethodCallHandler { [self] call, result in
        switch call.method {
        case "awake":
          UIApplication.shared.isIdleTimerDisabled = call.arguments as? Bool ?? false
          result(nil)
        case "allowRest":
          if #available(iOS 16.2, *) {
            result(ActivityAuthorizationInfo().areActivitiesEnabled)
          } else {
            result(false)
          }
        case "rest":
          if #available(iOS 16.2, *) { show(call.arguments as? [String: Any]) }
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
  }

  @available(iOS 16.2, *)
  private func show(_ rest: [String: Any]?) {
    let content = rest.flatMap(content)
    let earlier = before
    before = Task { @MainActor in
      await earlier?.value
      let running = Activity<RestAttributes>.activities
      guard let content else {
        for activity in running { await activity.end(nil, dismissalPolicy: .immediate) }
        return
      }
      if let activity = running.first {
        await activity.update(content)
      } else {
        // Refused in the background or by the settings: the app itself still counts.
        _ = try? Activity.request(attributes: RestAttributes(), content: content)
      }
    }
  }

  @available(iOS 16.2, *)
  private func content(_ rest: [String: Any]) -> ActivityContent<RestAttributes.ContentState>? {
    func date(_ key: String) -> Date? {
      (rest[key] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
    }
    guard let since = date("since") else { return nil }
    let end = date("end")
    let state = RestAttributes.ContentState(
      title: rest["title"] as? String ?? "",
      overTitle: rest["overTitle"] as? String ?? "",
      text: rest["text"] as? String ?? "",
      since: since,
      end: end,
      color: (rest["color"] as? NSNumber)?.intValue ?? 0,
      overColor: (rest["overColor"] as? NSNumber)?.intValue ?? 0
    )
    return ActivityContent(
      state: state, staleDate: end ?? since.addingTimeInterval(RestAttributes.longest))
  }
}
