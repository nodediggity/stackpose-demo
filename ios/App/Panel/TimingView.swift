import DemoKit
import SwiftUI

/// Each step's time as a bar against the slowest, then the total.
struct TimingView: View {
    let timing: ServerTiming

    var body: some View {
        let scale = max(timing.total ?? 0, timing.steps.map(\.milliseconds).max() ?? 0, 1)
        if let cache = timing.cache {
            LabeledContent("From the cache", value: cache)
                .font(.callout.monospaced())
        }
        ForEach(Array(timing.steps.enumerated()), id: \.element.name) { index, step in
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(step.name).font(.callout.monospaced())
                    Spacer()
                    Text(milliseconds(step.milliseconds)).font(.callout.monospacedDigit()).foregroundStyle(.secondary)
                }
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(.tertiarySystemFill))
                        Capsule()
                            .fill(TimingView.colors[index % TimingView.colors.count].gradient)
                            .frame(width: max(6, proxy.size.width * step.milliseconds / scale))
                    }
                }
                .frame(height: 8)
            }
            .padding(.vertical, 2)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("timing-\(step.name)")
        }
        if let total = timing.total {
            LabeledContent("total", value: milliseconds(total))
                .font(.callout.monospaced().bold())
        }
    }

    private static let colors: [Color] = [.indigo, .teal, .orange, .pink, .purple, .green]

    private func milliseconds(_ value: Double) -> String {
        Duration.milliseconds(value).formatted(.units(allowed: [.milliseconds]))
    }
}
