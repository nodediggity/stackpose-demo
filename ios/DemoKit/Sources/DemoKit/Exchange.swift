import Foundation

/// One request to the demo and what came back, as the request panel shows it.
public struct Exchange: Equatable, Sendable {
    public struct Header: Equatable, Hashable, Sendable {
        public let name: String
        public let value: String

        public init(name: String, value: String) {
            self.name = name
            self.value = value
        }
    }

    /// What the app sent. A token is never shown, only that one was sent and its length.
    public struct Request: Equatable, Sendable {
        /// The method, path and query, such as `GET /demo/me`.
        public let line: String
        public let headers: [Header]
    }

    public let request: Request
    public let status: Int
    /// The response's headers that come from stackpose, in a fixed order.
    public let headers: [Header]
    public let timing: ServerTiming
    /// The whole round trip, measured on the device.
    public let elapsed: Duration
    /// The answer's body, indented when it's JSON.
    public let body: String
}

extension Exchange {
    /// The response headers the panel shows: what stackpose adds, and what says why a request was refused.
    static let shownHeaders = ["x-stackpose-cache", "x-stackpose-partial", "cache-control", "www-authenticate"]
}
