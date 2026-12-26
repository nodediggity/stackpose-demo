import Foundation

/// A response's `Server-Timing` header, as stackpose sends it: each step's time, the total, and for a cached answer
/// whether it was a hit or stale.
public struct ServerTiming: Equatable, Sendable {
    /// Each step's time, in the order stackpose sends them.
    public let steps: [Step]
    /// The whole request's time, in milliseconds.
    public let total: Double?
    /// `hit` or `stale` for a cached answer.
    public let cache: String?

    public struct Step: Equatable, Sendable {
        public let name: String
        public let milliseconds: Double

        public init(name: String, milliseconds: Double) {
            self.name = name
            self.milliseconds = milliseconds
        }
    }

    /// Reads the header. An entry it can't read is left out, so one odd entry doesn't hide the rest.
    public init(_ header: String?) {
        var steps: [Step] = []
        var total: Double?
        var cache: String?
        for entry in (header ?? "").split(separator: ",") {
            let parts = entry.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
            guard let name = parts.first, !name.isEmpty else { continue }
            let parameters = Dictionary(parts.dropFirst().compactMap(ServerTiming.parameter), uniquingKeysWith: { first, _ in first })
            if name == "cache" {
                cache = parameters["desc"]
            } else if let duration = parameters["dur"].flatMap(Double.init) {
                if name == "total" { total = duration } else { steps.append(Step(name: name, milliseconds: duration)) }
            }
        }
        self.steps = steps
        self.total = total
        self.cache = cache
    }
}

private extension ServerTiming {
    static func parameter(_ text: String) -> (String, String)? {
        let pair = text.split(separator: "=", maxSplits: 1)
        guard pair.count == 2 else { return nil }
        return (String(pair[0]), pair[1].trimmingCharacters(in: CharacterSet(charactersIn: "\"")))
    }
}
