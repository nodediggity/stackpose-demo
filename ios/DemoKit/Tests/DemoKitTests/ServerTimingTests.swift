import DemoKit
import Testing

struct ServerTimingTests {
    @Test func readsEachStepsTimeAndTheTotalInTheOrderStackposeSendsThem() {
        let timing = ServerTiming("user;dur=58, orders;dur=58, recommendations;dur=9, total;dur=67")

        #expect(timing.steps == [
            .init(name: "user", milliseconds: 58),
            .init(name: "orders", milliseconds: 58),
            .init(name: "recommendations", milliseconds: 9),
        ])
        #expect(timing.total == 67)
        #expect(timing.cache == nil)
    }

    @Test func readsACachedAnswersHitOrStaleFromItsDescription() {
        #expect(ServerTiming("cache;desc=hit, total;dur=3").cache == "hit")
        #expect(ServerTiming("cache;desc=\"stale\", total;dur=4").cache == "stale")
        #expect(ServerTiming("cache;desc=hit, total;dur=3").steps.isEmpty)
    }

    @Test func skipsEntriesItCantReadRatherThanFailingTheWholeHeader() {
        let timing = ServerTiming("user;dur=abc, ;dur=4, orders;dur=1.5, total")

        #expect(timing.steps == [.init(name: "orders", milliseconds: 1.5)])
        #expect(timing.total == nil)
    }

    @Test func aMissingHeaderHasNoSteps() {
        let timing = ServerTiming(nil)

        #expect(timing.steps.isEmpty)
        #expect(timing.total == nil)
    }
}
