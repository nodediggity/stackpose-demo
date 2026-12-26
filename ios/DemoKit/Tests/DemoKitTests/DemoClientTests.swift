import DemoKit
import Foundation
import Synchronization
import Testing

struct DemoClientTests {
    @Test func buildsEachRequestFromTheBaseURLThePathAndItsQuery() async throws {
        let (client, sent) = makeSUT()

        _ = await client.load(.product(id: "1", reviews: .fail, recommendations: .slow, inventory: .flaky, key: "k1"))

        let request = try #require(sent.requests.first)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.absoluteString == "https://demo.example/demo/products/1?reviews=fail&recommendations=slow&inventory=flaky&key=k1")
        #expect(request.value(forHTTPHeaderField: "accept") == "application/json")
    }

    @Test func eachDemoAsksItsOwnRoute() async throws {
        let (client, sent) = makeSUT()

        _ = await client.load(.overview(userID: "1"))
        _ = await client.load(.catalog(.cacheAPI))
        _ = await client.load(.catalog(.kv))
        _ = await client.load(.profile(appVersion: "1.0.0"))
        _ = await client.load(.feed)
        _ = await client.load(.me)
        _ = await client.load(.accountOrders)
        _ = await client.load(.partner)

        #expect(sent.requests.map { $0.url?.path() } == [
            "/demo/overview/1", "/demo/catalog", "/demo/catalog/global", "/demo/profile",
            "/demo/feed", "/demo/me", "/demo/account/orders", "/demo/partner",
        ])
    }

    @Test func sendsTheAppVersionOnlyWhereARouteReadsIt() async throws {
        let (client, sent) = makeSUT()

        _ = await client.load(.profile(appVersion: "2.1.0"))
        _ = await client.load(.overview(userID: "1"))

        #expect(sent.requests.map { $0.value(forHTTPHeaderField: "x-app-version") } == ["2.1.0", nil])
    }

    @Test func sendsTheUsersTokenOnlyToRoutesThatCheckOne() async throws {
        let (client, sent) = makeSUT(token: "secret-token")

        _ = await client.load(.feed)
        _ = await client.load(.me)
        _ = await client.load(.accountOrders)
        _ = await client.load(.overview(userID: "1"))
        _ = await client.load(.partner)

        #expect(sent.requests.map { $0.value(forHTTPHeaderField: "authorization") } == ["Bearer secret-token", "Bearer secret-token", "Bearer secret-token", nil, nil])
    }

    @Test func signedOutARouteThatNeedsATokenIsAskedWithoutOneSoTheScreenShowsStackposeRefusingIt() async throws {
        let (client, sent) = makeSUT(token: nil, answer: .init(status: 401, body: try fixture("error-invalid-token")))

        let response = await client.load(.me)

        #expect(sent.requests.first?.value(forHTTPHeaderField: "authorization") == nil)
        #expect(response.failure == .refused(StackposeError(code: "invalid_token", message: "the request's token isn't valid")))
        #expect(response.exchange?.status == 401)
    }

    @Test func theExchangeShowsTheRequestWithTheTokenHidden() async throws {
        let (client, _) = makeSUT(token: "secret-token")

        let exchange = try #require(await client.load(.me).exchange)

        #expect(exchange.request.line == "GET /demo/me")
        #expect(exchange.request.headers.contains(.init(name: "authorization", value: "Bearer •••• (12 characters)")))
        #expect(!exchange.request.headers.map(\.value).joined().contains("secret-token"))
    }

    @Test func aGoodAnswerIsMappedAndItsExchangeHasTheStatusStackposesHeadersTimingAndBody() async throws {
        let answer = StubAnswer(status: 200, body: Data(#"{"partner":"Example Outfitters","products":[]}"#.utf8), headers: [
            "server-timing": "catalog;dur=286, total;dur=286",
            "x-stackpose-cache": "miss",
            "content-type": "application/json",
        ])
        let (client, _) = makeSUT(answer: answer, elapsed: .milliseconds(312))

        let response = await client.load(.partner)

        #expect(response.value == PartnerCatalog.init(partner: "Example Outfitters", products: []))
        let exchange = try #require(response.exchange)
        #expect(exchange.status == 200)
        #expect(exchange.headers == [.init(name: "x-stackpose-cache", value: "miss")])
        #expect(exchange.timing.total == 286)
        #expect(exchange.elapsed == .milliseconds(312))
        #expect(exchange.body == """
        {
          "partner": "Example Outfitters",
          "products": []
        }
        """)
    }

    @Test func stackposesErrorIsAFailureTheScreenCanExplainWithItsExchange() async throws {
        let (client, _) = makeSUT(answer: .init(status: 502, body: try fixture("error-upstream-status")))

        let response = await client.load(.overview(userID: "99"))

        #expect(response.failure == .refused(StackposeError(code: "upstream_status", message: "the upstream answered 404", step: "product", status: 404)))
        #expect(response.exchange?.status == 502)
    }

    @Test func anAnswerTheScreenCantReadIsAFailureThatStillShowsWhatCameBack() async throws {
        let (client, _) = makeSUT(answer: .init(status: 200, body: Data("not json".utf8)))

        let response = await client.load(.partner)

        #expect(response.failure == .unreadable)
        #expect(response.exchange?.body == "not json")
    }

    @Test func whenNothingComesBackTheFailureSaysSoAndThereIsNoExchange() async throws {
        let client = DemoClient(baseURL: URL(string: "https://demo.example")!, send: { _ in throw URLError(.notConnectedToInternet) }, token: { nil }, stopwatch: { { .zero } })

        let response = await client.load(.partner)

        #expect(response.failure == .unreachable)
        #expect(response.exchange == nil)
    }
}

// MARK: - Helpers

private struct StubAnswer: Sendable {
    var status = 200
    var body = Data("{}".utf8)
    var headers: [String: String] = [:]
}

private final class Sent: Sendable {
    private let store = Mutex<[URLRequest]>([])
    var requests: [URLRequest] { store.withLock { $0 } }
    func append(_ request: URLRequest) { store.withLock { $0.append(request) } }
}

private func makeSUT(token: String? = nil, answer: StubAnswer = StubAnswer(), elapsed: Duration = .zero) -> (DemoClient, Sent) {
    let sent = Sent()
    let client = DemoClient(
        baseURL: URL(string: "https://demo.example")!,
        send: { request in
            sent.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: answer.status, httpVersion: "HTTP/2", headerFields: answer.headers)!
            return (answer.body, response)
        },
        token: { token },
        stopwatch: { { elapsed } }
    )
    return (client, sent)
}
