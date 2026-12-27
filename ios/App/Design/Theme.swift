import DemoKit
import SwiftUI

enum Theme {
    /// A trail green: the demo is an outdoor shop.
    static let accent = Color(red: 0.11, green: 0.52, blue: 0.42)
    static let corner: CGFloat = 14
}

/// Each demo, as the home screen lists it and its screen introduces it.
enum Feature: CaseIterable {
    case composition, failures, caching, versions, feed, claims, forwarding, partner

    var title: LocalizedStringKey {
        switch self {
        case .composition: "One call, three upstreams"
        case .failures: "When upstreams fail"
        case .caching: "Stale while it refreshes"
        case .versions: "App versions"
        case .feed: "Signed in or out"
        case .claims: "Your token's claims"
        case .forwarding: "Passing on your token"
        case .partner: "stackpose signing in as itself"
        }
    }

    /// The same as `title`, for accessibility identifiers.
    var id: String {
        switch self {
        case .composition: "One call, three upstreams"
        case .failures: "When upstreams fail"
        case .caching: "Stale while it refreshes"
        case .versions: "App versions"
        case .feed: "Signed in or out"
        case .claims: "Your token's claims"
        case .forwarding: "Passing on your token"
        case .partner: "stackpose signing in as itself"
        }
    }

    var subtitle: LocalizedStringKey {
        switch self {
        case .composition: "Your home screen from three APIs, in one request"
        case .failures: "A product page that survives a broken API"
        case .caching: "A catalogue served from cache while it updates"
        case .versions: "Old and new apps each get the answer they expect"
        case .feed: "A feed that gets personal once you sign in"
        case .claims: "An answer built from who you are"
        case .forwarding: "Your orders, from an API that checks you too"
        case .partner: "A partner API that only stackpose may call"
        }
    }

    var symbol: String {
        switch self {
        case .composition: "square.stack.3d.up.fill"
        case .failures: "exclamationmark.triangle.fill"
        case .caching: "clock.arrow.circlepath"
        case .versions: "arrow.triangle.branch"
        case .feed: "sparkles"
        case .claims: "key.fill"
        case .forwarding: "arrow.right.arrow.left.circle"
        case .partner: "building.2.fill"
        }
    }

    var color: Color {
        switch self {
        case .composition: .indigo
        case .failures: .orange
        case .caching: .teal
        case .versions: .purple
        case .feed: .blue
        case .claims: .pink
        case .forwarding: .green
        case .partner: .brown
        }
    }
}

/// A coloured rounded square with a white symbol, as Settings shows beside each row.
struct IconTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 34

    var body: some View {
        // A shape with the symbol drawn on it, so VoiceOver skips it: the row's title already says what it is.
        RoundedRectangle(cornerRadius: size * 0.26)
            .fill(color.gradient)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.48, weight: .semibold))
                    .foregroundStyle(.white)
                    .accessibilityHidden(true)
            }
            .accessibilityHidden(true)
    }
}

/// A small coloured capsule with a label, for a status or a header's value.
struct Pill: View {
    let text: String
    var symbol: String?
    var color: Color = .secondary

    var body: some View {
        Label {
            Text(text)
        } icon: {
            if let symbol { Image(systemName: symbol) }
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .foregroundStyle(color)
        .background(color.opacity(0.14), in: .capsule)
    }
}

/// An order's status, coloured by how far along it is.
struct StatusBadge: View {
    let status: String

    var body: some View {
        Pill(text: status.capitalized, color: color)
    }

    private var color: Color {
        switch status {
        case "delivered": .green
        case "shipped": .blue
        case "processing": .orange
        default: .secondary
        }
    }
}

/// A product's picture: the demo's upstream has no real photos, so each product gets a symbol on a tinted tile.
struct ProductArt: View {
    let name: String
    var size: CGFloat = 64

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.22)
            .fill(ProductArt.color(for: name).opacity(0.14).gradient)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: ProductArt.symbol(for: name))
                    .font(.system(size: size * 0.42, weight: .medium))
                    .foregroundStyle(ProductArt.color(for: name))
                    .accessibilityHidden(true)
            }
            .accessibilityHidden(true)
    }

    static func symbol(for name: String) -> String {
        switch name {
        case "Trail shoes": "shoe.2.fill"
        case "Rain jacket": "cloud.rain.fill"
        case "Water bottle": "waterbottle.fill"
        case "Head torch": "flashlight.on.fill"
        case "Day pack": "backpack.fill"
        case "Wool socks": "snowflake"
        case "Map case": "map.fill"
        case "Compass": "location.north.circle.fill"
        default: "bag.fill"
        }
    }

    static func color(for name: String) -> Color {
        let colors: [Color] = [.orange, .blue, .teal, .indigo, .green, .pink, .brown, .purple]
        return colors[abs(name.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }) % colors.count]
    }
}

/// A product as a card in a row or grid.
struct ProductCard: View {
    let name: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ProductArt(name: name, size: 88)
            Text(name).font(.subheadline.weight(.semibold)).lineLimit(1)
            if let detail {
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(width: 96, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Products side by side, scrolling sideways.
struct ProductRow: View {
    let products: [ProductSummary]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 14) {
                ForEach(products, id: \.self) { ProductCard(name: $0.name) }
            }
            .padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
    }
}

/// A round picture of a person, or their initials while it loads or when there's none.
struct Avatar: View {
    let name: String
    var url: URL?
    var size: CGFloat = 56

    var body: some View {
        AsyncImage(url: url) { image in
            image.resizable().scaledToFill()
        } placeholder: {
            Text(initials)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.accent.gradient)
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
    }

    private var initials: String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
    }
}

extension Int {
    /// Pence as pounds, such as £22.50.
    var pounds: String {
        (Decimal(self) / 100).formatted(.currency(code: "GBP"))
    }
}

