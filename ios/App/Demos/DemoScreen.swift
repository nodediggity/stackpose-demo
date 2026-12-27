import DemoKit
import SwiftUI

/// The layout every demo shares: what it shows, the choices for the request, what the app would show, and, under the
/// hood, the exchange that made it.
struct DemoScreen<Value: Sendable & Equatable, Controls: View, Answer: View>: View {
    let feature: Feature
    let summary: LocalizedStringKey
    let tryThis: LocalizedStringKey
    let loader: Loader<Value>
    @ViewBuilder let controls: () -> Controls
    @ViewBuilder let answer: (Value, Exchange?) -> Answer

    var body: some View {
        List {
            Section {
                Intro(feature: feature, summary: summary, tryThis: tryThis)
            }
            Section {
                controls()
                SendButton(isLoading: loader.state == .loading) { loader.load() }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
            }
            switch loader.state {
            case .idle:
                EmptyView()
            case .loading:
                Section {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("Asking stackpose…").foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
            case .loaded(let response):
                Section {
                    switch response.result {
                    case .success(let value): answer(value, response.exchange)
                    case .failure(let failure): FailureView(failure: failure)
                    }
                } header: {
                    Label("In the app", systemImage: "iphone")
                }
                if let exchange = response.exchange {
                    ExchangePanel(exchange: exchange)
                }
            }
        }
        .navigationTitle(feature.title)
        .navigationBarTitleDisplayMode(.inline)
        .animation(.default, value: loader.state == .loading)
    }
}

/// What the demo shows, and what to try.
private struct Intro: View {
    let feature: Feature
    let summary: LocalizedStringKey
    let tryThis: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                IconTile(symbol: feature.symbol, color: feature.color, size: 44)
                Text(summary).font(.subheadline)
            }
            // One element, read as the summary: the icon only decorates it.
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("summary")
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.yellow)
                    .accessibilityHidden(true)
                Text(tryThis).font(.footnote)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.yellow.opacity(0.12), in: .rect(cornerRadius: 10))
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Text("Try this: \(Text(tryThis))"))
        }
        .padding(.vertical, 6)
    }
}

private struct SendButton: View {
    let isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Send request", systemImage: "paperplane.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(isLoading)
        .accessibilityIdentifier("send")
    }
}

/// Why there's no answer, in words, with stackpose's code.
struct FailureView: View {
    let failure: Failure

    var body: some View {
        switch failure {
        case .refused(let error):
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: error.code == "invalid_token" ? "lock.fill" : "xmark.octagon.fill")
                        .font(.title2)
                        .foregroundStyle(error.code == "invalid_token" ? .orange : .red)
                        .accessibilityHidden(true)
                    Text(error.code == "invalid_token" ? "Sign in to see this" : "Something went wrong")
                        .font(.headline)
                }
                Text(error.code == "invalid_token" ? "stackpose refused the request: it needs a valid token, and it never called the upstream. Sign in, then send it again." : "stackpose answered with an error.")
                    .font(.subheadline)
                HStack(spacing: 8) {
                    Text(error.code)
                        .font(.footnote.monospaced().weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color(.tertiarySystemFill), in: .capsule)
                        .accessibilityIdentifier("errorCode")
                    if let step = error.step {
                        Text("step \(step)").font(.footnote.monospaced()).foregroundStyle(.secondary)
                    }
                }
                Text(error.message).font(.footnote).foregroundStyle(.secondary)
            }
            .padding(.vertical, 6)
        case .unreadable:
            Label("Something came back, but not the answer this screen expects. Under the hood shows what.", systemImage: "questionmark.circle")
        case .unreachable:
            Label("Nothing came back. Check the connection, then send it again.", systemImage: "wifi.exclamationmark")
        }
    }
}
