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
            feature: .caching,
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
            let cache = exchange?.headers.first { $0.name == "x-stackpose-cache" }?.value ?? "not cached"
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Shop the range").font(.title3.weight(.semibold))
                    Text("Made at \(catalog.madeAt.formatted(.dateTime.hour().minute().second())), upstream call \(catalog.call)")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                CacheBadge(cache: cache)
                    .accessibilityIdentifier("cache")
            }
            .padding(.vertical, 4)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 14)], spacing: 16) {
                ForEach(catalog.products, id: \.self) { item in
                    ProductCard(name: item.name, detail: item.priceCents?.pounds)
                }
            }
            .padding(.vertical, 6)
        }
    }
}

/// The cache's verdict on this answer: a hit and a stale answer both came from the cache.
private struct CacheBadge: View {
    let cache: String

    var body: some View {
        Pill(text: cache, symbol: symbol, color: color)
            .accessibilityLabel("Cache: \(cache)")
    }

    private var symbol: String {
        switch cache {
        case "hit": "bolt.fill"
        case "stale": "clock.arrow.circlepath"
        case "miss": "arrow.down.circle"
        default: "circle.dashed"
        }
    }

    private var color: Color {
        switch cache {
        case "hit": .green
        case "stale": .orange
        case "miss": .blue
        default: .secondary
        }
    }
}
