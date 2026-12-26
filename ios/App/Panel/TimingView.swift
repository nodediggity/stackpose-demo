import DemoKit
import SwiftUI

/// Each step's time as a bar against the slowest, then the total.
struct TimingView: View {
    let timing: ServerTiming

    var body: some View {
        let scale = max(timing.total ?? 0, timing.steps.map(\.milliseconds).max() ?? 0, 1)
        if let cache = timing.cache {
            LabeledContent("cache", value: cache).font(.callout.monospaced())
        }
        ForEach(timing.steps, id: \.name) { step in
            ProgressView(value: step.milliseconds, total: scale) {
                HStack {
                    Text(step.name).font(.callout.monospaced())
                    Spacer()
                    Text(milliseconds(step.milliseconds)).monospacedDigit()
                }
            }
            .accessibilityIdentifier("timing-\(step.name)")
        }
        if let total = timing.total {
            LabeledContent("total", value: milliseconds(total)).font(.callout.monospaced().bold())
        }
    }

    private func milliseconds(_ value: Double) -> String {
        Duration.milliseconds(value).formatted(.units(allowed: [.milliseconds]))
    }
}
