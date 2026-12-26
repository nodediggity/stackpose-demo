import Observation

/// Runs one demo request at a time for a screen. A new load replaces one still running, so an older answer never shows.
@MainActor @Observable
public final class Loader<Value: Sendable & Equatable> {
    public enum State: Equatable {
        case idle
        case loading
        case loaded(Response<Value>)
    }

    public private(set) var state: State = .idle

    private let route: @MainActor () async -> Response<Value>
    /// The current load and the one it replaced, so `settled()` can wait for both. Older ones are already ignored.
    @ObservationIgnored private var tasks: [Task<Void, Never>] = []
    @ObservationIgnored private var latest = 0

    public init(_ route: @escaping @MainActor () async -> Response<Value>) {
        self.route = route
    }

    public func load() {
        for task in tasks { task.cancel() }
        latest += 1
        let number = latest
        state = .loading
        // Immediate, so the request has started by the time the tap that asked for it returns.
        let task = Task.immediate { [weak self] in
            guard let self else { return }
            let response = await route()
            guard !Task.isCancelled, number == latest else { return }
            state = .loaded(response)
        }
        tasks = [tasks.last, task].compactMap(\.self)
    }

    /// Waits for every load that has started to finish, for tests and previews.
    public func settled() async {
        for task in tasks {
            await task.value
        }
    }
}
