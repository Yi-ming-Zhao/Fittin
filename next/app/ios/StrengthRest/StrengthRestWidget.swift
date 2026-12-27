import ActivityKit
import SwiftUI
import WidgetKit

/// The rest on the lock screen and in the Dynamic Island. The system counts it up by itself
/// and draws it again in the other colour when the activity becomes stale, which is when the
/// planned rest is over: the app need not be awake for either.
@main
struct StrengthRestWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: RestAttributes.self) { context in
      HStack {
        VStack(alignment: .leading, spacing: 2) {
          Text(title(context)).font(.subheadline).foregroundStyle(color(context))
          Text(context.state.text).font(.headline)
        }
        Spacer()
        time(context).font(.system(size: 34, weight: .semibold, design: .rounded))
      }
      .padding()
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) { icon(context) }
        DynamicIslandExpandedRegion(.center) { Text(context.state.text).lineLimit(1) }
        DynamicIslandExpandedRegion(.trailing) { time(context).frame(maxWidth: 64) }
      } compactLeading: {
        icon(context)
      } compactTrailing: {
        time(context).frame(maxWidth: 48)
      } minimal: {
        icon(context)
      }
    }
  }

  private typealias Rest = ActivityViewContext<RestAttributes>

  private func over(_ rest: Rest) -> Bool {
    guard let end = rest.state.end else { return false }
    return rest.isStale || end <= Date()
  }

  private func title(_ rest: Rest) -> String {
    over(rest) ? rest.state.overTitle : rest.state.title
  }

  private func color(_ rest: Rest) -> Color {
    let argb = over(rest) ? rest.state.overColor : rest.state.color
    let part = { (shift: Int) in Double((argb >> shift) & 0xff) / 255 }
    return Color(red: part(16), green: part(8), blue: part(0))
  }

  private func icon(_ rest: Rest) -> some View {
    Image(systemName: "stopwatch").foregroundStyle(color(rest))
  }

  private func time(_ rest: Rest) -> some View {
    let since = rest.state.since
    return Text(
      timerInterval: since...since.addingTimeInterval(RestAttributes.longest),
      countsDown: false, showsHours: false
    )
    .monospacedDigit()
    .multilineTextAlignment(.trailing)
    .foregroundStyle(color(rest))
  }
}
