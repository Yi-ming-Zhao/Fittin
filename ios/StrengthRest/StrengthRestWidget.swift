import ActivityKit
import SwiftUI
import WidgetKit

@main
struct StrengthRestWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: RestAttributes.self) { context in
      HStack {
        Label(context.state.label, systemImage: "timer")
        Spacer()
        countdown(context.state)
      }
      .padding()
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) { Image(systemName: "timer") }
        DynamicIslandExpandedRegion(.center) { Text(context.state.label) }
        DynamicIslandExpandedRegion(.trailing) { countdown(context.state) }
      } compactLeading: {
        Image(systemName: "timer")
      } compactTrailing: {
        countdown(context.state).frame(maxWidth: 50)
      } minimal: {
        Image(systemName: "timer")
      }
    }
  }
  private func countdown(_ state: RestAttributes.ContentState) -> some View {
    Text(timerInterval: state.start...state.end, countsDown: true, showsHours: false)
      .monospacedDigit().multilineTextAlignment(.trailing)
  }
}
