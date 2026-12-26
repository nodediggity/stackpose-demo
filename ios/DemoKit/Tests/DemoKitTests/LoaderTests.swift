import DemoKit
import Foundation
import Testing

@MainActor
struct LoaderTests {
    @Test func startsIdleAndShowsLoadingUntilTheAnswerComes() async throws {
        let gate = Gate<Response<Int>>()
        let loader = Loader { await gate.wait() }
        #expect(loader.state == .idle)

        loader.load()

        #expect(loader.state == .loading)
        await gate.open(with: response(1))
        await loader.settled()
        #expect(loader.state == .loaded(response(1)))
    }

    @Test func aNewLoadReplacesTheOneStillRunningSoAnOlderAnswerNeverShows() async throws {
        let first = Gate<Response<Int>>()
        let second = Gate<Response<Int>>()
        var gates = [first, second]
        let loader = Loader { await gates.removeFirst().wait() }

        loader.load()
        loader.load()
        await second.open(with: response(2))
        await first.open(with: response(1))
        await loader.settled()

        #expect(loader.state == .loaded(response(2)))
    }

    @Test func callsTheRouteOncePerLoad() async throws {
        var calls = 0
        let loader = Loader { calls += 1; return response(calls) }

        loader.load()
        await loader.settled()
        loader.load()
        await loader.settled()

        #expect(calls == 2)
        #expect(loader.state == .loaded(response(2)))
    }
}

private func response(_ value: Int) -> Response<Int> {
    Response(result: .success(value), exchange: nil)
}

/// Holds a load until the test answers it.
private actor Gate<Value: Sendable> {
    private var value: Value?
    private var waiters: [CheckedContinuation<Value, Never>] = []

    func wait() async -> Value {
        if let value { return value }
        return await withCheckedContinuation { waiters.append($0) }
    }

    func open(with value: Value) {
        self.value = value
        for waiter in waiters { waiter.resume(returning: value) }
        waiters.removeAll()
    }
}
