import ActivityKit
import Foundation

/// The rest between two sets, as the app tells it to its Live Activity.
@available(iOS 16.2, *)
struct RestAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    let title: String
    let overTitle: String
    /// The next set.
    let text: String
    let since: Date
    /// When the planned rest is over; none when nothing is planned.
    let end: Date?
    /// ARGB.
    let color: Int
    let overColor: Int
  }

  /// Nobody rests longer: the workout was left open.
  static let longest: TimeInterval = 3600
}
