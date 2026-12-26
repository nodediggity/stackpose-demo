import Foundation

/// `/demo/me`: a token is required, and the answer is built from its claims.
public struct Me: Equatable, Sendable {
    public let sub: String
    public let name: String
    public let scopes: [String]

    public static func map(_ data: Data) throws(AnswerError) -> Me {
        let remote = try Answer.decode(RemoteMe.self, from: data)
        return Me(sub: remote.sub, name: remote.name, scopes: (remote.scopes ?? "").split(separator: " ").map(String.init))
    }
}

private struct RemoteMe: Decodable {
    let sub: String
    let name: String
    let scopes: String?
}
