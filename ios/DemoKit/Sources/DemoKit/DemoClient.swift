import Foundation

/// Asks the deployed demo, and keeps what came back for the request panel.
public struct DemoClient: Sendable {
    public typealias Send = @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)
    /// Starts timing, and gives a function that reads the time since.
    public typealias Stopwatch = @Sendable () -> @Sendable () -> Duration

    private let baseURL: URL
    private let send: Send
    private let token: @Sendable () async -> String?
    private let stopwatch: Stopwatch

    public init(baseURL: URL, send: @escaping Send, token: @escaping @Sendable () async -> String?, stopwatch: @escaping Stopwatch) {
        self.baseURL = baseURL
        self.send = send
        self.token = token
        self.stopwatch = stopwatch
    }

    public func load<Value>(_ endpoint: Endpoint<Value>) async -> Response<Value> {
        let (request, shown) = await makeRequest(for: endpoint)
        let elapsed = stopwatch()
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await send(request)
        } catch {
            return Response(result: .failure(.unreachable), exchange: nil)
        }
        let exchange = Exchange(
            request: shown,
            status: response.statusCode,
            headers: Exchange.shownHeaders.compactMap { name in response.value(forHTTPHeaderField: name).map { Exchange.Header(name: name, value: $0) } },
            timing: ServerTiming(response.value(forHTTPHeaderField: "server-timing")),
            elapsed: elapsed(),
            body: PrettyJSON.format(data)
        )
        return Response(result: DemoClient.result(of: endpoint, data: data, status: response.statusCode), exchange: exchange)
    }
}

/// What came back from one route: its answer or why there isn't one, and the exchange when anything came back.
public struct Response<Value: Sendable>: Sendable {
    public let result: Result<Value, Failure>
    public let exchange: Exchange?

    public init(result: Result<Value, Failure>, exchange: Exchange?) {
        self.result = result
        self.exchange = exchange
    }

    public var value: Value? { try? result.get() }

    public var failure: Failure? {
        guard case .failure(let failure) = result else { return nil }
        return failure
    }
}

/// Why a route gave no answer.
public enum Failure: Error, Equatable, Sendable {
    /// stackpose answered with its error.
    case refused(StackposeError)
    /// Something came back, but not an answer the screen could read.
    case unreadable
    /// Nothing came back, such as when the device is offline.
    case unreachable
}

private extension DemoClient {
    func makeRequest<Value>(for endpoint: Endpoint<Value>) async -> (URLRequest, Exchange.Request) {
        var url = baseURL.appending(path: endpoint.path)
        if !endpoint.query.isEmpty { url.append(queryItems: endpoint.query) }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        var shown = [Exchange.Header(name: "accept", value: "application/json")]
        shown += endpoint.headers
        for header in shown { request.setValue(header.value, forHTTPHeaderField: header.name) }
        if endpoint.token == .sent, let token = await token() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "authorization")
            shown.append(Exchange.Header(name: "authorization", value: "Bearer •••• (\(token.count) characters)"))
        }
        let target = url.query().map { "\(url.path())?\($0)" } ?? url.path()
        return (request, Exchange.Request(line: "GET \(target)", headers: shown))
    }

    static func result<Value>(of endpoint: Endpoint<Value>, data: Data, status: Int) -> Result<Value, Failure> {
        guard status == 200 else {
            guard let error = try? StackposeError.map(data) else { return .failure(.unreadable) }
            return .failure(.refused(error))
        }
        do {
            return .success(try endpoint.map(data))
        } catch {
            return .failure(.unreadable)
        }
    }
}

extension Response: Equatable where Value: Equatable {}
