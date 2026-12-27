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

/// The demo user's email and password, which are published, with a button to copy the password for Auth0's page.
private struct DemoLogin: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            LabeledContent("Email", value: Auth0Account.demoEmail)
            HStack {
                LabeledContent("Password", value: Auth0Account.demoPassword)
                Button("Copy", systemImage: "doc.on.doc") { UIPasteboard.general.string = Auth0Account.demoPassword }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Copy the password")
            }
        }
        .font(.footnote.monospaced())
    }
}

private struct SignInRow: View {
    let session: Session
    /// Signing in ends with swapping Auth0's code for tokens, which takes a moment after the sheet closes.
    @State private var isSigningIn = false

    var body: some View {
        if isSigningIn {
            ProgressView("Signing in…")
        } else {
            row
        }
    }

    @ViewBuilder private var row: some View {
        switch session.state {
        case .unknown:
            ProgressView()
        case .signedOut:
            VStack(alignment: .leading, spacing: 6) {
                Button("Sign in as the demo user", systemImage: "person.crop.circle") {
                    isSigningIn = true
                    Task {
                        await session.signIn()
                        isSigningIn = false
                    }
                }
                    .accessibilityIdentifier("signIn")
                Text("Signed out. The token screens show what stackpose does without one.")
                    .font(.footnote).foregroundStyle(.secondary)
                DemoLogin()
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
