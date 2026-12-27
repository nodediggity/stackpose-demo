import DemoKit
import SwiftUI

/// The home screen: a welcome, the account, and every demo, grouped by the stackpose feature it shows.
struct DemoList: View {
    let client: DemoClient
    let session: Session

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Welcome()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                Section {
                    AccountCard(session: session)
                }
                Section {
                    row(.composition) { OverviewDemo(client: client) }
                    row(.failures) { FailuresDemo(client: client) }
                } header: {
                    Text("Shaping and composing")
                }
                Section("Caching") {
                    row(.caching) { CachingDemo(client: client) }
                }
                Section("Versions") {
                    row(.versions) { VersionsDemo(client: client) }
                }
                Section {
                    row(.feed) { FeedDemo(client: client) }
                    row(.claims) { MeDemo(client: client) }
                    row(.forwarding) { AccountOrdersDemo(client: client) }
                    row(.partner) { PartnerDemo(client: client) }
                } header: {
                    Text("Tokens")
                } footer: {
                    Text("Every screen asks demo.stackpose.dev, a stackpose Worker built from one YAML file. The upstream APIs are made up.")
                }
            }
            .navigationTitle("stackpose demo")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Link(destination: URL(string: "https://github.com/nodediggity/stackpose-demo")!) {
                        Label("Source code", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                }
            }
        }
        .tint(Theme.accent)
    }

    private func row(_ feature: Feature, @ViewBuilder destination: @escaping () -> some View) -> some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 14) {
                IconTile(symbol: feature.symbol, color: feature.color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(feature.title).font(.body.weight(.medium))
                    Text(feature.subtitle).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
        // The UI tests find each demo by its title.
        .accessibilityIdentifier(feature.id)
    }
}

/// What this app is, in a sentence, over the shop's colours.
private struct Welcome: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "mountain.2.fill")
                Text("An outdoor shop, served by stackpose")
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white.opacity(0.9))
            Text("Each screen is one feature, working for real.")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
            Text("Send a request to see what the app gets, then scroll down to see what stackpose did to make it.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            LinearGradient(colors: [Theme.accent, Theme.accent.mix(with: .indigo, by: 0.45)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: .rect(cornerRadius: 22)
        )
    }
}

/// Who's signed in, or the demo user's details and a button to sign in as them.
private struct AccountCard: View {
    let session: Session
    /// Signing in ends with swapping Auth0's code for tokens, which takes a moment after the sheet closes.
    @State private var isSigningIn = false

    var body: some View {
        if isSigningIn {
            HStack(spacing: 14) {
                ProgressView()
                Text("Signing in…").foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        } else {
            switch session.state {
            case .unknown:
                ProgressView().frame(maxWidth: .infinity).padding(.vertical, 8)
            case .signedOut:
                signedOut
            case .signedIn:
                signedIn
            }
        }
    }

    private var signedOut: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("You're browsing as a guest").font(.headline)
                    Text("The token screens show what stackpose does without one.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            Button {
                isSigningIn = true
                Task {
                    await session.signIn()
                    isSigningIn = false
                }
            } label: {
                Label("Sign in as the demo user", systemImage: "person.crop.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("signIn")
            DemoLogin()
            if let problem = session.problem {
                Label(problem, systemImage: "exclamationmark.circle.fill")
                    .font(.footnote).foregroundStyle(.red)
            }
        }
        .padding(.vertical, 6)
    }

    private var signedIn: some View {
        HStack(spacing: 14) {
            Avatar(name: "Demo user", size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text("Demo user").font(.headline)
                Text(Auth0Account.demoEmail).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Sign out") { Task { await session.signOut() } }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("signOut")
        }
        .padding(.vertical, 4)
    }
}

/// The demo user's email and password, which are published, with a button to copy the password for Auth0's page.
private struct DemoLogin: View {
    @State private var copied = false

    var body: some View {
        VStack(spacing: 0) {
            LabeledContent("Email", value: Auth0Account.demoEmail)
                .padding(.vertical, 8)
            Divider()
            HStack {
                LabeledContent("Password", value: Auth0Account.demoPassword)
                Button(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc") {
                    UIPasteboard.general.string = Auth0Account.demoPassword
                    copied = true
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .accessibilityLabel(copied ? "Password copied" : "Copy the password")
                .contentTransition(.symbolEffect(.replace))
            }
            .padding(.vertical, 8)
        }
        .font(.footnote.monospaced())
        .padding(.horizontal, 12)
        .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 10))
    }
}
