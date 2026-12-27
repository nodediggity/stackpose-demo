import DemoKit
import SwiftUI

/// What was sent and what came back: the parts stackpose adds are what each demo is about.
struct ExchangePanel: View {
    let exchange: Exchange

    var body: some View {
        Section {
            HStack(spacing: 10) {
                StatusPill(status: exchange.status)
                    .accessibilityIdentifier("status")
                Text(exchange.request.line).font(.callout.monospaced()).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 0)
                Text(exchange.elapsed.formatted(.units(allowed: [.milliseconds])))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        } header: {
            Label("Under the hood", systemImage: "gearshape.2.fill")
        } footer: {
            Text("The round trip, from this phone to the edge and back.")
        }
        if !exchange.timing.steps.isEmpty || exchange.timing.cache != nil {
            Section {
                TimingView(timing: exchange.timing)
            } header: {
                Text("Each step, from Server-Timing")
            } footer: {
                Text("Steps that don't wait on each other run at the same time, so they can add up to more than the total.")
            }
        }
        Section("Headers stackpose sent back") {
            ForEach(exchange.headers, id: \.self) { header in
                HeaderRow(header: header)
            }
        }
        Section("Headers the app sent") {
            ForEach(exchange.request.headers, id: \.self) { header in
                HeaderRow(header: header)
            }
        }
        Section("Body") {
            Text(exchange.body)
                .font(.caption.monospaced())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 10))
                .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                .accessibilityIdentifier("body")
        }
    }
}

/// The status code, green when it worked, orange when the request was refused, red when the server failed.
private struct StatusPill: View {
    let status: Int

    var body: some View {
        Text("\(status)")
            .font(.footnote.monospacedDigit().weight(.bold))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .foregroundStyle(.white)
            .background(color, in: .capsule)
            .accessibilityLabel("Status \(status)")
            .accessibilityValue("\(status)")
    }

    private var color: Color {
        switch status {
        case 200..<300: .green
        case 400..<500: .orange
        default: .red
        }
    }
}

private struct HeaderRow: View {
    let header: Exchange.Header

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(header.name).font(.caption.monospaced().weight(.semibold))
                    .foregroundStyle(isStackpose ? Theme.accent : .secondary)
                if isStackpose {
                    Image(systemName: "sparkle").font(.caption2).foregroundStyle(Theme.accent).accessibilityHidden(true)
                }
            }
            Text(header.value).font(.callout.monospaced())
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("header-\(header.name)")
    }

    /// The headers stackpose itself adds, which are what the demos point at.
    private var isStackpose: Bool {
        header.name.hasPrefix("x-stackpose") || header.name == "server-timing"
    }
}
