import Foundation

/// An answer that didn't have what its screen needs.
public enum AnswerError: Error, Equatable {
    case unreadable
}

enum Answer {
    /// Decodes a private DTO, hiding the decoder's details: the screen only needs to know the answer was unusable.
    static func decode<DTO: Decodable>(_ type: DTO.Type, from data: Data) throws(AnswerError) -> DTO {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw .unreadable
        }
    }

    /// stackpose's `madeAt`, an ISO 8601 time with milliseconds.
    static func date(_ text: String) throws(AnswerError) -> Date {
        do {
            return try Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text)
        } catch {
            throw .unreadable
        }
    }
}

/// A product as a list shows it.
public struct ProductSummary: Equatable, Hashable, Sendable {
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

/// An order as a list shows it.
public struct Order: Equatable, Hashable, Sendable {
    public let id: String
    public let status: String

    public init(id: String, status: String) {
        self.id = id
        self.status = status
    }
}

struct RemoteProductSummary: Decodable {
    let id: String
    let name: String

    var summary: ProductSummary { ProductSummary(id: id, name: name) }
}

struct RemoteOrder: Decodable {
    let id: String
    let status: String

    var order: Order { Order(id: id, status: status) }
}
