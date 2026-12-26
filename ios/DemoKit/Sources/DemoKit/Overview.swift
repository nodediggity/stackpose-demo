import Foundation

/// `/demo/overview/:userId`: one call from the app, three upstream calls, shaped to what the screen shows.
public struct Overview: Equatable, Sendable {
    public let name: String
    public let avatar: URL?
    public let orders: [Order]
    public let recommended: [ProductSummary]

    public static func map(_ data: Data) throws(AnswerError) -> Overview {
        let remote = try Answer.decode(RemoteOverview.self, from: data)
        return Overview(name: remote.name, avatar: URL(string: remote.avatar ?? ""), orders: remote.orders.map(\.order), recommended: remote.recommended.map(\.summary))
    }
}

private struct RemoteOverview: Decodable {
    let name: String
    let avatar: String?
    let orders: [RemoteOrder]
    let recommended: [RemoteProductSummary]
}
