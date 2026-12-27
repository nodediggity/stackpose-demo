import Auth0
import DemoKit
import OSLog

/// Signs in with the demo's Auth0 tenant, using the client in Auth0.plist and PKCE, and keeps the credentials in
/// the Keychain.
final class Auth0Account: Account {
    /// The API stackpose checks tokens for: its `tokens.audience`.
    private static let audience = "https://demo.stackpose.dev"
    /// `offline_access` gets a refresh token, so the user stays signed in after the access token's hour.
    private static let scope = "openid profile offline_access read:profile"

    /// The demo's one user. Sign-up is off, and anyone may sign in as this user, so its password is published.
    /// A daily job sets it back and revokes the user's refresh tokens.
    static let demoEmail = "demo@stackpose.dev"
    static let demoPassword = "stackpose-demo-2026"

    private let credentials = CredentialsManager(authentication: Auth0.authentication())
    private let logger = Logger(subsystem: "dev.stackpose.demo", category: "sign-in")

    func hasKeptCredentials() -> Bool {
        credentials.canRenew() || credentials.hasValid()
    }

    func signIn() async throws {
        // Ephemeral: Auth0's web session isn't kept, so there's no browser session to end when signing out.
        let signedIn = try await Auth0.webAuth()
            .audience(Auth0Account.audience)
            .scope(Auth0Account.scope)
            .useEphemeralSession()
            // Fills in the email on Auth0's page, so only the password needs typing.
            .parameters(["login_hint": Auth0Account.demoEmail])
            .start()
        try credentials.store(credentials: signedIn)
    }

    func signOut() async {
        do {
            try credentials.clear()
        } catch {
            logger.error("couldn't clear the kept credentials: \(error.localizedDescription, privacy: .public)")
        }
    }

    func accessToken() async throws -> String? {
        guard hasKeptCredentials() else { return nil }
        return try await credentials.credentials().accessToken
    }
}
