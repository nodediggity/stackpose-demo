import DemoKit
import Foundation
import Testing

@MainActor
struct SessionTests {
    @Test func startsSignedInWhenCredentialsAreKeptFromBefore() async {
        let session = Session(account: StubAccount(kept: true))

        await session.restore()

        #expect(session.state == .signedIn)
    }

    @Test func signingInAndOutChangesTheStateAndWhetherThereIsAToken() async {
        let account = StubAccount(kept: false)
        let session = Session(account: account)
        await session.restore()
        #expect(session.state == .signedOut)
        #expect(await session.token() == nil)

        await session.signIn()
        #expect(session.state == .signedIn)
        #expect(await session.token() == "token-1")

        await session.signOut()
        #expect(session.state == .signedOut)
        #expect(await session.token() == nil)
    }

    @Test func aCancelledOrFailedSignInStaysSignedOutAndSaysWhy() async {
        let session = Session(account: StubAccount(kept: false, signInError: StubError.cancelled))

        await session.signIn()

        #expect(session.state == .signedOut)
        #expect(session.problem == "cancelled")
    }

    @Test func whenTheKeptTokenCantBeRenewedTheSessionSignsOut() async {
        let account = StubAccount(kept: true, tokenError: StubError.expired)
        let session = Session(account: account)
        await session.restore()

        #expect(await session.token() == nil)
        #expect(session.state == .signedOut)
    }
}

private enum StubError: Error, CustomStringConvertible {
    case cancelled, expired
    var description: String { self == .cancelled ? "cancelled" : "expired" }
}

@MainActor
private final class StubAccount: Account {
    private var signedIn: Bool
    private let signInError: (any Error)?
    private let tokenError: (any Error)?
    private var issued = 0

    init(kept: Bool, signInError: (any Error)? = nil, tokenError: (any Error)? = nil) {
        signedIn = kept
        self.signInError = signInError
        self.tokenError = tokenError
    }

    func hasKeptCredentials() -> Bool { signedIn }

    func signIn() async throws {
        if let signInError { throw signInError }
        signedIn = true
    }

    func signOut() async { signedIn = false }

    func accessToken() async throws -> String? {
        if let tokenError { throw tokenError }
        guard signedIn else { return nil }
        issued += 1
        return "token-\(issued)"
    }
}
