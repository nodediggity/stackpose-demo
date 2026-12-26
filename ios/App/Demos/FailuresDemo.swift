import DemoKit
import SwiftUI

struct FailuresDemo: View {
    typealias Behaviour = Endpoint<Product>.Behaviour

    @Observable final class Choices {
        var reviews = Behaviour.ok
        var recommendations = Behaviour.ok
        var inventory = Behaviour.ok
    }

    @State private var choices: Choices
    @State private var loader: Loader<Product>

    init(client: DemoClient) {
        let choices = Choices()
        _choices = State(initialValue: choices)
        _loader = State(initialValue: Loader {
            // A new key each time, so a flaky upstream fails this request's first call, and the retry shows.
            await client.load(.product(id: "1", reviews: choices.reviews, recommendations: choices.recommendations, inventory: choices.inventory, key: UUID().uuidString))
        })
    }

    var body: some View {
        DemoScreen(
            title: "When upstreams fail",
            summary: "Each part of this product comes from its own upstream call, and each says what stackpose does when it fails: reviews are left out, recommendations fall back to an empty list, and stock makes the answer partial. Inventory is retried once.",
            tryThis: "Make inventory flaky: its first call fails, the retry works, and the answer is whole. Make it fail, and the answer is partial, with x-stackpose-partial and _errors saying which step failed. Slow goes past the 1.5 s timeout.",
            loader: loader
        ) {
            BehaviourPicker(title: "Reviews (omit)", selection: $choices.reviews)
                .accessibilityIdentifier("reviewsMode")
            BehaviourPicker(title: "Recommendations (default)", selection: $choices.recommendations)
                .accessibilityIdentifier("recommendationsMode")
            BehaviourPicker(title: "Inventory (partial, retried)", selection: $choices.inventory)
                .accessibilityIdentifier("inventoryMode")
        } answer: { product, _ in
            LabeledContent("Name", value: product.name)
            LabeledContent("Price", value: Decimal(product.priceCents) / 100, format: .currency(code: "GBP"))
            LabeledContent("Reviews", value: product.reviews.map { "\($0.count)" } ?? "Left out")
                .accessibilityIdentifier("reviews")
            LabeledContent("Recommended", value: product.recommended.isEmpty ? "None (the default)" : product.recommended.map(\.name).formatted(.list(type: .and)))
                .accessibilityIdentifier("recommended")
            LabeledContent("In stock", value: product.inStock.map { "\($0)" } ?? "Unknown: the answer is partial")
                .accessibilityIdentifier("inStock")
            ForEach(product.failedSteps, id: \.self) { failed in
                LabeledContent("Failed: \(failed.step)", value: [failed.code, failed.status.map { "\($0)" }].compactMap(\.self).joined(separator: " "))
            }
        }
    }
}

private struct BehaviourPicker: View {
    let title: LocalizedStringKey
    @Binding var selection: Endpoint<Product>.Behaviour

    var body: some View {
        Picker(title, selection: $selection) {
            ForEach(Endpoint<Product>.Behaviour.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
    }
}
