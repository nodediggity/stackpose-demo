import DemoKit
import Foundation

/// Builds the app's objects: the client for the deployed demo, and the session that signs in with Auth0.
struct Composition {
    static let demo = URL(string: "https://demo.stackpose.dev")!

    let client: DemoClient
    let session: Session

    /// `-signedOut` gives an account that never signs in, so UI tests don't depend on the simulator's keychain.
    init(arguments: [String]) {
        let account: any Account = arguments.contains("-signedOut") ? SignedOutAccount() : Auth0Account()
        let session = Session(account: account)
        self.session = session
        client = DemoClient(
            baseURL: Composition.demo,
            send: Composition.makeSend(),
            token: { await session.token() },
            stopwatch: {
                let clock = ContinuousClock()
                let start = clock.now
                return { start.duration(to: clock.now) }
            }
        )
    }

    /// No device cache, so what the caching screens show is stackpose's cache, not URLSession's.
    private static func makeSend() -> DemoClient.Send {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        let urlSession = URLSession(configuration: configuration)
        return { request in
            let (data, response) = try await urlSession.data(for: request)
            guard let response = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            return (data, response)
        }
    }
}

/// An account that's never signed in.
final class SignedOutAccount: Account {
    func hasKeptCredentials() -> Bool { false }
    func signIn() async throws { throw URLError(.userAuthenticationRequired) }
    func signOut() async {}
    func accessToken() async throws -> String? { nil }
}
