import Foundation

/// `/demo/catalog` and `/demo/catalog/global`: a cached answer, saying when and on which call the upstream made it.
public struct Catalog: Equatable, Sendable {
    public let madeAt: Date
    public let call: Int
    public let products: [Item]

    public struct Item: Equatable, Hashable, Sendable {
        public let id: String
        public let name: String
        /// Only the Cache API route asks for prices.
        public let priceCents: Int?
    }

    public static func map(_ data: Data) throws(AnswerError) -> Catalog {
        let remote = try Answer.decode(RemoteCatalog.self, from: data)
        return Catalog(madeAt: try Answer.date(remote.madeAt), call: remote.call, products: remote.products.map { Item(id: $0.id, name: $0.name, priceCents: $0.priceCents) })
    }
}

private struct RemoteCatalog: Decodable {
    struct Item: Decodable { let id: String; let name: String; let priceCents: Int? }

    let madeAt: String
    let call: Int
    let products: [Item]
}
