import DemoKit
import SwiftUI

struct FeedDemo: View {
    @State private var loader: Loader<Feed>

    init(client: DemoClient) {
        _loader = State(initialValue: Loader { await client.load(.feed) })
    }

    var body: some View {
        DemoScreen(
            title: "Signed in or out",
            summary: "This route's token is optional. Signed out, everyone gets the same feed. Signed in, stackpose checks the token and adds picks for that user, read from the token's sub claim.",
            tryThis: "Send it signed out, then sign in and send it again.",
            loader: loader
        ) {
            EmptyView()
        } answer: { feed, _ in
            LabeledContent("Signed in as", value: feed.signedInAs ?? "Nobody")
                .accessibilityIdentifier("signedInAs")
            LabeledContent("Feed", value: feed.items.map(\.name).formatted(.list(type: .and)))
            ForEach(feed.forYou, id: \.self) { pick in
                LabeledContent(pick.name, value: pick.reason)
            }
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
            title: "Your token's claims",
            summary: "This route needs a valid token. stackpose checks its signature against Auth0's published keys, its issuer, audience and expiry, before anything else runs. The answer is built from its claims, and cached for each user apart.",
            tryThis: "Signed out, stackpose answers 401 and never calls the upstream. Signed in, see your sub and scopes.",
            loader: loader
        ) {
            EmptyView()
        } answer: { me, _ in
            LabeledContent("sub", value: me.sub)
            LabeledContent("Name", value: me.name)
            LabeledContent("Scopes", value: me.scopes.joined(separator: " "))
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
            title: "Passing on your token",
            summary: "stackpose checks your token, then passes it on to the upstream, which checks it again and answers with your orders. The upstream says whose token it saw.",
            tryThis: "Compare the sub here with the one on Your token's claims.",
            loader: loader
        ) {
            EmptyView()
        } answer: { account, _ in
            LabeledContent("The upstream saw", value: account.sub)
            ForEach(account.orders, id: \.self) { order in
                LabeledContent(order.id, value: order.status)
            }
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
            title: "stackpose signing in as itself",
            summary: "This upstream only trusts stackpose, never the app. stackpose gets its own token from Auth0 with client credentials, keeps it until it expires, and sends it. The app never sees the client's secret or the token.",
            tryThis: "Send it more than once: the first call includes getting the token, so it's slower.",
            loader: loader
        ) {
            EmptyView()
        } answer: { catalog, _ in
            LabeledContent("Partner", value: catalog.partner)
            ForEach(catalog.products, id: \.self) { Text($0.name) }
        }
    }
}
