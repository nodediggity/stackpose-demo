import Observation

/// Where the user signs in. The app's is Auth0; tests use a stub.
@MainActor
public protocol Account: AnyObject {
    /// Whether credentials from an earlier sign-in are kept on the device.
    func hasKeptCredentials() -> Bool
    func signIn() async throws
    func signOut() async
    /// A valid access token, renewed if it has expired, or `nil` when signed out.
    func accessToken() async throws -> String?
}

/// Whether the user is signed in, and their token for the routes that check one.
@MainActor @Observable
public final class Session {
    public enum State: Equatable {
        case unknown
        case signedOut
        case signedIn
    }

    public private(set) var state: State = .unknown
    /// Why the last sign-in didn't work, for the screen to show.
    public private(set) var problem: String?

    private let account: any Account

    public init(account: any Account) {
        self.account = account
    }

    public func restore() async {
        state = account.hasKeptCredentials() ? .signedIn : .signedOut
    }

    public func signIn() async {
        do {
            try await account.signIn()
            problem = nil
            state = .signedIn
        } catch {
            problem = String(describing: error)
            state = .signedOut
        }
    }

    public func signOut() async {
        await account.signOut()
        state = .signedOut
    }

    /// The token to send, or `nil` signed out. A kept token that can't be renewed signs the user out.
    public func token() async -> String? {
        do {
            return try await account.accessToken()
        } catch {
            await signOut()
            return nil
        }
    }
}
