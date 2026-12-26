import Foundation

/// `/demo/feed`: a token is optional. Signed in, the feed adds picks for the user.
public struct Feed: Equatable, Sendable {
    public let items: [ProductSummary]
    public let forYou: [Pick]
    /// The token's `sub`, when the request had a valid token.
    public let signedInAs: String?

    public struct Pick: Equatable, Hashable, Sendable {
        public let id: String
        public let name: String
        public let reason: String
    }

    public static func map(_ data: Data) throws(AnswerError) -> Feed {
        let remote = try Answer.decode(RemoteFeed.self, from: data)
        return Feed(items: remote.items.map(\.summary), forYou: (remote.forYou ?? []).map { Pick(id: $0.id, name: $0.name, reason: $0.reason) }, signedInAs: remote.signedInAs)
    }
}

private struct RemoteFeed: Decodable {
    struct Pick: Decodable { let id: String; let name: String; let reason: String }

    let items: [RemoteProductSummary]
    let forYou: [Pick]?
    let signedInAs: String?
}
