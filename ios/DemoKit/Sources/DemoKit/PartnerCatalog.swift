import Foundation

/// `/demo/partner`: the upstream trusts only stackpose's own service token, never the app.
public struct PartnerCatalog: Equatable, Sendable {
    public init(partner: String, products: [ProductSummary]) {
        self.partner = partner
        self.products = products
    }

    public let partner: String
    public let products: [ProductSummary]

    public static func map(_ data: Data) throws(AnswerError) -> PartnerCatalog {
        let remote = try Answer.decode(RemotePartnerCatalog.self, from: data)
        return PartnerCatalog(partner: remote.partner, products: remote.products.map(\.summary))
    }
}

private struct RemotePartnerCatalog: Decodable {
    let partner: String
    let products: [RemoteProductSummary]
}
