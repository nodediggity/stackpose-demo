import DemoKit
import SwiftUI

struct OverviewDemo: View {
    @Observable final class Choices {
        var userID = "1"
    }

    @State private var choices: Choices
    @State private var loader: Loader<Overview>

    init(client: DemoClient) {
        let choices = Choices()
        _choices = State(initialValue: choices)
        _loader = State(initialValue: Loader { await client.load(.overview(userID: choices.userID)) })
    }

    var body: some View {
        DemoScreen(
            feature: .composition,
            summary: "The app asks once. stackpose calls the user, their orders and recommendations, and sends back only the fields this screen shows. The upstream's user also has an email, an address and internal notes, and none of them reach the app.",
            tryThis: "Look at Server-Timing: user and orders run at the same time, and recommendations waits for user, because it reads the user's id.",
            loader: loader
        ) {
            Picker("Signed in as", selection: $choices.userID) {
                ForEach(["1", "2", "3", "4", "5"], id: \.self) { Text("User \($0)").tag($0) }
            }
            .accessibilityIdentifier("user")
        } answer: { overview, _ in
            HStack(spacing: 14) {
                Avatar(name: overview.name, url: overview.avatar)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Welcome back").font(.subheadline).foregroundStyle(.secondary)
                    Text(overview.name).font(.title3.weight(.semibold))
                        .accessibilityIdentifier("name")
                }
            }
            .padding(.vertical, 4)
            VStack(alignment: .leading, spacing: 10) {
                Text("Your orders").font(.headline)
                ForEach(overview.orders, id: \.self) { order in
                    HStack {
                        Image(systemName: "shippingbox.fill").foregroundStyle(.secondary).accessibilityHidden(true)
                        Text(order.id).font(.callout.monospaced())
                        Spacer()
                        StatusBadge(status: order.status)
                    }
                }
            }
            .padding(.vertical, 4)
            VStack(alignment: .leading, spacing: 10) {
                Text("Picked for you").font(.headline)
                ProductRow(products: overview.recommended)
            }
            .padding(.vertical, 4)
        }
    }
}
