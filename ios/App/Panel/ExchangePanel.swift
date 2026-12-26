import DemoKit
import SwiftUI

/// What was sent and what came back: the parts stackpose adds are what each demo is about.
struct ExchangePanel: View {
    let exchange: Exchange

    var body: some View {
        Section("Request") {
            Text(exchange.request.line).font(.callout.monospaced())
            ForEach(exchange.request.headers, id: \.self) { header in
                HeaderRow(header: header)
            }
        }
        Section("Response") {
            LabeledContent("Status", value: "\(exchange.status)")
                .accessibilityIdentifier("status")
            LabeledContent("Round trip", value: exchange.elapsed.formatted(.units(allowed: [.milliseconds])))
            ForEach(exchange.headers, id: \.self) { header in
                HeaderRow(header: header)
            }
        }
        if !exchange.timing.steps.isEmpty || exchange.timing.cache != nil {
            Section {
                TimingView(timing: exchange.timing)
            } header: {
                Text("Server-Timing")
            } footer: {
                Text("Each step's time at the edge. Steps that don't wait on each other run at the same time, so they can add up to more than the total.")
            }
        }
        Section("Body") {
            Text(exchange.body)
                .font(.caption.monospaced())
                .textSelection(.enabled)
                .accessibilityIdentifier("body")
        }
    }
}

private struct HeaderRow: View {
    let header: Exchange.Header

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(header.name).font(.caption.monospaced()).foregroundStyle(.secondary)
            Text(header.value).font(.callout.monospaced())
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("header-\(header.name)")
    }
}
