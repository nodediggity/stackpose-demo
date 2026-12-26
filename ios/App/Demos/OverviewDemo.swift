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
            title: "One call, three upstreams",
            summary: "The app asks once. stackpose calls the user, their orders and recommendations, and sends back only the fields this screen shows. The upstream's user also has an email, an address and internal notes, and none of them reach the app.",
            tryThis: "Look at Server-Timing: user and orders run at the same time, and recommendations waits for user, because it reads the user's id.",
            loader: loader
        ) {
            Picker("User", selection: $choices.userID) {
                ForEach(["1", "2", "3", "4", "5"], id: \.self) { Text("User \($0)").tag($0) }
            }
            .accessibilityIdentifier("user")
        } answer: { overview, _ in
            LabeledContent("Name", value: overview.name)
                .accessibilityIdentifier("name")
            ForEach(overview.orders, id: \.self) { order in
                LabeledContent(order.id, value: order.status)
            }
            LabeledContent("Recommended", value: overview.recommended.map(\.name).formatted(.list(type: .and)))
        }
    }
}
