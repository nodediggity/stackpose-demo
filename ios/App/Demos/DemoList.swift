import DemoKit
import SwiftUI

/// Every demo, grouped by the stackpose feature it shows.
struct DemoList: View {
    let client: DemoClient
    let session: Session

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SignInRow(session: session)
                }
                Section("Shaping and composing") {
                    NavigationLink("One call, three upstreams") { OverviewDemo(client: client) }
                    NavigationLink("When upstreams fail") { FailuresDemo(client: client) }
                }
                Section("Caching") {
                    NavigationLink("Stale while it refreshes") { CachingDemo(client: client) }
                }
                Section("Versions") {
                    NavigationLink("App versions") { VersionsDemo(client: client) }
                }
                Section("Tokens") {
                    NavigationLink("Signed in or out") { FeedDemo(client: client) }
                    NavigationLink("Your token's claims") { MeDemo(client: client) }
                    NavigationLink("Passing on your token") { AccountOrdersDemo(client: client) }
                    NavigationLink("stackpose signing in as itself") { PartnerDemo(client: client) }
                }
            }
            .navigationTitle("stackpose demo")
        }
    }
}

private struct SignInRow: View {
    let session: Session

    var body: some View {
        switch session.state {
        case .unknown:
            ProgressView()
        case .signedOut:
            VStack(alignment: .leading, spacing: 4) {
                Button("Sign in or sign up", systemImage: "person.crop.circle") { Task { await session.signIn() } }
                    .accessibilityIdentifier("signIn")
                Text("Signed out. The token screens show what stackpose does without one.")
                    .font(.footnote).foregroundStyle(.secondary)
                if let problem = session.problem {
                    Text(problem).font(.footnote).foregroundStyle(.red)
                }
            }
        case .signedIn:
            VStack(alignment: .leading, spacing: 4) {
                Label("Signed in", systemImage: "person.crop.circle.badge.checkmark")
                Button("Sign out", role: .destructive) { Task { await session.signOut() } }
                    .accessibilityIdentifier("signOut")
            }
        }
    }
}
