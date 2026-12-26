import DemoKit
import SwiftUI

struct CachingDemo: View {
    @Observable final class Choices {
        var store = CacheStore.cacheAPI
    }

    @State private var choices: Choices
    @State private var loader: Loader<Catalog>

    init(client: DemoClient) {
        let choices = Choices()
        _choices = State(initialValue: choices)
        _loader = State(initialValue: Loader { await client.load(.catalog(choices.store)) })
    }

    var body: some View {
        DemoScreen(
            title: "Stale while it refreshes",
            summary: "The catalog is cached. In the Cache API it's fresh for a minute, then served stale for up to an hour while stackpose refreshes it in the background. In KV, shared by every data centre, it's fresh for 10 minutes.",
            tryThis: "Send it twice: the second answer is a hit, with the same time and call number. Wait past a minute and send again: it's stale, still the old answer, and the next one is the refreshed answer.",
            loader: loader
        ) {
            Picker("Kept in", selection: $choices.store) {
                Text("Cache API").tag(CacheStore.cacheAPI)
                Text("KV").tag(CacheStore.kv)
            }
            .pickerStyle(.segmented)
        } answer: { catalog, exchange in
            LabeledContent("Cache", value: exchange?.headers.first { $0.name == "x-stackpose-cache" }?.value ?? "not cached")
                .accessibilityIdentifier("cache")
            LabeledContent("Made", value: catalog.madeAt, format: .dateTime.hour().minute().second())
            LabeledContent("Upstream call", value: "\(catalog.call)")
            LabeledContent("Products", value: "\(catalog.products.count)")
        }
    }
}
