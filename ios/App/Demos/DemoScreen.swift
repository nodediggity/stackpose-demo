import DemoKit
import SwiftUI

/// The layout every demo shares: what it shows, the choices for the request, the answer, and the exchange.
struct DemoScreen<Value: Sendable & Equatable, Controls: View, Answer: View>: View {
    let title: LocalizedStringKey
    let summary: LocalizedStringKey
    let tryThis: LocalizedStringKey
    let loader: Loader<Value>
    @ViewBuilder let controls: () -> Controls
    @ViewBuilder let answer: (Value, Exchange?) -> Answer

    var body: some View {
        List {
            Section {
                Text(summary)
                Label(tryThis, systemImage: "hand.point.right")
                    .foregroundStyle(.secondary)
            }
            Section {
                controls()
                Button("Send request", systemImage: "paperplane") { loader.load() }
                    .accessibilityIdentifier("send")
            }
            switch loader.state {
            case .idle:
                EmptyView()
            case .loading:
                Section { ProgressView().frame(maxWidth: .infinity) }
            case .loaded(let response):
                Section("Answer") {
                    switch response.result {
                    case .success(let value): answer(value, response.exchange)
                    case .failure(let failure): FailureView(failure: failure)
                    }
                }
                if let exchange = response.exchange {
                    ExchangePanel(exchange: exchange)
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Why there's no answer, in words, with stackpose's code.
struct FailureView: View {
    let failure: Failure

    var body: some View {
        switch failure {
        case .refused(let error):
            VStack(alignment: .leading, spacing: 4) {
                Text(error.code == "invalid_token" ? "stackpose refused the request: it needs a valid token. Sign in, then send it again." : "stackpose answered with an error.")
                Text(error.code).font(.body.monospaced()).accessibilityIdentifier("errorCode")
                Text(error.message).foregroundStyle(.secondary)
                if let step = error.step {
                    LabeledContent("Step", value: step)
                }
            }
        case .unreadable:
            Text("Something came back, but not the answer this screen expects. The exchange below shows what.")
        case .unreachable:
            Text("Nothing came back. Check the connection, then send it again.")
        }
    }
}
