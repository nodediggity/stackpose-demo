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
            feature: .failures,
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
            HStack(spacing: 16) {
                ProductArt(name: product.name, size: 88)
                VStack(alignment: .leading, spacing: 6) {
                    Text(product.name).font(.title3.weight(.semibold))
                    Text(product.priceCents.pounds).font(.title3).foregroundStyle(Theme.accent)
                    StockLine(inStock: product.inStock)
                }
            }
            .padding(.vertical, 6)
            VStack(alignment: .leading, spacing: 8) {
                Text("Reviews").font(.headline)
                if let reviews = product.reviews {
                    ForEach(reviews, id: \.self) { review in
                        HStack {
                            Text(review.author).font(.subheadline)
                            Spacer()
                            Stars(count: review.stars)
                        }
                    }
                    Text("\(reviews.count) reviews").font(.caption).foregroundStyle(.secondary)
                        .accessibilityIdentifier("reviews")
                } else {
                    Text("Left out: reviews failed, and this step's rule is to omit them.")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .accessibilityIdentifier("reviews")
                }
            }
            .padding(.vertical, 4)
            VStack(alignment: .leading, spacing: 8) {
                Text("You might also like").font(.headline)
                if product.recommended.isEmpty {
                    Text("None (the default): recommendations failed, so stackpose sent an empty list.")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .accessibilityIdentifier("recommended")
                } else {
                    ProductRow(products: product.recommended)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("recommended")
                }
            }
            .padding(.vertical, 4)
            if !product.failedSteps.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("The answer is partial", systemImage: "exclamationmark.triangle.fill")
                        .font(.headline).foregroundStyle(.orange)
                    ForEach(product.failedSteps, id: \.self) { failed in
                        HStack {
                            Text(failed.step).font(.callout.monospaced())
                            Spacer()
                            Text([failed.code, failed.status.map { "\($0)" }].compactMap(\.self).joined(separator: " "))
                                .font(.callout.monospaced()).foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}

/// How many are in stock, or that nobody knows, because the inventory step failed.
private struct StockLine: View {
    let inStock: Int?

    var body: some View {
        Group {
            if let inStock {
                Label("\(inStock) in stock", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                Label("Unknown: the answer is partial", systemImage: "questionmark.circle.fill").foregroundStyle(.orange)
            }
        }
        .font(.footnote.weight(.medium))
        .accessibilityIdentifier("inStock")
    }
}

private struct Stars: View {
    let count: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<5, id: \.self) { index in
                Image(systemName: index < count ? "star.fill" : "star")
            }
        }
        .font(.caption)
        .foregroundStyle(.yellow)
        .accessibilityElement()
        .accessibilityLabel("\(count) of 5 stars")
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
