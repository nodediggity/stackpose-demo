import Foundation

/// `/demo/products/:id`: each part can fail in its own way, and the answer says which did.
public struct Product: Equatable, Sendable {
    public let name: String
    public let priceCents: Int
    /// `nil` when the reviews step failed and was left out (`onError: omit`), unlike an empty list.
    public let reviews: [Review]?
    /// Empty when the recommendations step failed (`onError: default`).
    public let recommended: [ProductSummary]
    /// `nil` when the inventory step failed and the answer is partial (`onError: partial`).
    public let inStock: Int?
    public let failedSteps: [FailedStep]

    public struct Review: Equatable, Hashable, Sendable {
        public let author: String
        public let stars: Int
    }

    public static func map(_ data: Data) throws(AnswerError) -> Product {
        let remote = try Answer.decode(RemoteProduct.self, from: data)
        return Product(
            name: remote.name,
            priceCents: remote.priceCents,
            reviews: remote.reviews?.map { Review(author: $0.author, stars: $0.stars) },
            recommended: remote.recommended.map(\.summary),
            inStock: remote.inStock,
            failedSteps: (remote._errors ?? []).map { FailedStep(step: $0.step, code: $0.code, status: $0.status) }
        )
    }
}

/// A step stackpose couldn't complete, named in a partial answer's `_errors`.
public struct FailedStep: Equatable, Hashable, Sendable {
    public let step: String
    public let code: String
    public let status: Int?

    public init(step: String, code: String, status: Int?) {
        self.step = step
        self.code = code
        self.status = status
    }
}

private struct RemoteProduct: Decodable {
    struct Review: Decodable { let author: String; let stars: Int }
    struct Failure: Decodable { let step: String; let code: String; let status: Int? }

    let name: String
    let priceCents: Int
    let reviews: [Review]?
    let recommended: [RemoteProductSummary]
    let inStock: Int?
    let _errors: [Failure]?
}
