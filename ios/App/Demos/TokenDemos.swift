import DemoKit
import SwiftUI

struct FeedDemo: View {
    @State private var loader: Loader<Feed>

    init(client: DemoClient) {
        _loader = State(initialValue: Loader { await client.load(.feed) })
    }

    var body: some View {
        DemoScreen(
            feature: .feed,
            summary: "This route's token is optional. Signed out, everyone gets the same feed. Signed in, stackpose checks the token and adds picks for that user, read from the token's sub claim.",
            tryThis: "Send it signed out, then sign in and send it again.",
            loader: loader
        ) {
            EmptyView()
        } answer: { feed, _ in
            Group {
                if let signedInAs = feed.signedInAs {
                    Label("Signed in as \(signedInAs)", systemImage: "person.crop.circle.badge.checkmark")
                        .foregroundStyle(.green)
                } else {
                    Label("Signed in as Nobody: everyone gets this feed", systemImage: "person.crop.circle.badge.questionmark")
                        .foregroundStyle(.secondary)
                }
            }
            .font(.subheadline.weight(.medium))
            .accessibilityIdentifier("signedInAs")
            if !feed.forYou.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("For you").font(.headline)
                    ForEach(feed.forYou, id: \.self) { pick in
                        HStack(spacing: 12) {
                            ProductArt(name: pick.name, size: 48)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pick.name).font(.subheadline.weight(.semibold))
                                Text(pick.reason).font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("Popular right now").font(.headline)
                ProductRow(products: feed.items)
            }
            .padding(.vertical, 4)
        }
    }
}

struct MeDemo: View {
    @State private var loader: Loader<Me>

    init(client: DemoClient) {
        _loader = State(initialValue: Loader { await client.load(.me) })
    }

    var body: some View {
        DemoScreen(
            feature: .claims,
            summary: "This route needs a valid token. stackpose checks its signature against Auth0's published keys, its issuer, audience and expiry, before anything else runs. The answer is built from its claims, and cached for each user apart.",
            tryThis: "Signed out, stackpose answers 401 and never calls the upstream. Signed in, see your sub and scopes.",
            loader: loader
        ) {
            EmptyView()
        } answer: { me, _ in
            HStack(spacing: 14) {
                IconTile(symbol: "person.badge.key.fill", color: .pink, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Your token says you are").font(.footnote).foregroundStyle(.secondary)
                    Text(me.sub).font(.callout.monospaced().weight(.semibold))
                        .lineLimit(1).truncationMode(.middle)
                    Text(me.name).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            VStack(alignment: .leading, spacing: 8) {
                Text("What your token allows").font(.headline)
                ForEach(me.scopes, id: \.self) { scope in
                    Label(scope, systemImage: "checkmark.seal.fill")
                        .font(.callout.monospaced())
                        .foregroundStyle(Theme.accent)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

struct AccountOrdersDemo: View {
    @State private var loader: Loader<AccountOrders>

    init(client: DemoClient) {
        _loader = State(initialValue: Loader { await client.load(.accountOrders) })
    }

    var body: some View {
        DemoScreen(
            feature: .forwarding,
            summary: "stackpose checks your token, then passes it on to the upstream, which checks it again and answers with your orders. The upstream says whose token it saw.",
            tryThis: "Compare the sub here with the one on Your token's claims.",
            loader: loader
        ) {
            EmptyView()
        } answer: { account, _ in
            VStack(alignment: .leading, spacing: 4) {
                Label("The upstream saw your token", systemImage: "checkmark.shield.fill")
                    .font(.subheadline.weight(.medium)).foregroundStyle(.green)
                Text(account.sub).font(.caption.monospaced()).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle)
            }
            .padding(.vertical, 4)
            VStack(alignment: .leading, spacing: 10) {
                Text("Your orders").font(.headline)
                ForEach(account.orders, id: \.self) { order in
                    HStack {
                        Image(systemName: "shippingbox.fill").foregroundStyle(.secondary).accessibilityHidden(true)
                        Text(order.id).font(.callout.monospaced())
                        Spacer()
                        StatusBadge(status: order.status)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }
}

struct PartnerDemo: View {
    @State private var loader: Loader<PartnerCatalog>

    init(client: DemoClient) {
        _loader = State(initialValue: Loader { await client.load(.partner) })
    }

    var body: some View {
        DemoScreen(
            feature: .partner,
            summary: "This upstream only trusts stackpose, never the app. stackpose gets its own token from Auth0 with client credentials, keeps it until it expires, and sends it. The app never sees the client's secret or the token.",
            tryThis: "Send it more than once: the first call includes getting the token, so it's slower.",
            loader: loader
        ) {
            EmptyView()
        } answer: { catalog, _ in
            HStack(spacing: 12) {
                IconTile(symbol: "building.2.fill", color: .brown, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("From our partner").font(.footnote).foregroundStyle(.secondary)
                    Text(catalog.partner).font(.headline)
                }
            }
            .padding(.vertical, 4)
            ProductRow(products: catalog.products)
        }
    }
}
