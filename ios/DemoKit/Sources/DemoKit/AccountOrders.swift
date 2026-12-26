import Foundation

/// `/demo/account/orders`: the upstream checks the user's own token, which stackpose passes on.
public struct AccountOrders: Equatable, Sendable {
    /// Who the upstream saw signed in.
    public let sub: String
    public let orders: [Order]

    public static func map(_ data: Data) throws(AnswerError) -> AccountOrders {
        let remote = try Answer.decode(RemoteAccountOrders.self, from: data)
        return AccountOrders(sub: remote.sub, orders: remote.orders.map(\.order))
    }
}

private struct RemoteAccountOrders: Decodable {
    let sub: String
    let orders: [RemoteOrder]
}
