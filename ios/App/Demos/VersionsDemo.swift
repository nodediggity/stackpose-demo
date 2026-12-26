import DemoKit
import SwiftUI

struct VersionsDemo: View {
    @Observable final class Choices {
        var appVersion = "2.1.0"
    }

    @State private var choices: Choices
    @State private var loader: Loader<Profile>

    init(client: DemoClient) {
        let choices = Choices()
        _choices = State(initialValue: choices)
        _loader = State(initialValue: Loader { await client.load(.profile(appVersion: choices.appVersion)) })
    }

    var body: some View {
        DemoScreen(
            title: "App versions",
            summary: "The app sends its version in x-app-version. Version 2 and later read the profile from the upstream's v2 API, which has pronouns. Older apps keep the v1 answer. Both versions share their other steps through one shared block.",
            tryThis: "Switch between 1.4.0 and 2.1.0 and compare the bodies. A version that isn't one is refused.",
            loader: loader
        ) {
            Picker("x-app-version", selection: $choices.appVersion) {
                ForEach(["1.4.0", "2.1.0", "latest"], id: \.self) { Text($0).tag($0) }
            }
            .accessibilityIdentifier("appVersion")
        } answer: { profile, _ in
            LabeledContent("Name", value: profile.name)
            LabeledContent("Pronouns", value: profile.pronouns ?? "Not in this version's answer")
                .accessibilityIdentifier("pronouns")
            ForEach(profile.promotions, id: \.self) { Text($0) }
        }
    }
}
