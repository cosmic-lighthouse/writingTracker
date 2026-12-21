import Foundation
import Testing
@testable import writingTracker

/// Tests for the hand-operated session timer.
/// Each test uses fixed dates, so the results never depend on how fast the Mac is.
@MainActor
struct SessionTimerTests {
    /// A fixed starting moment; other moments are "this many seconds later".
    let t0 = Date(timeIntervalSinceReferenceDate: 0)
    func at(_ seconds: TimeInterval) -> Date { t0.addingTimeInterval(seconds) }

    @Test func newTimerIsIdleWithNoTime() {
        let timer = SessionTimer()
        #expect(timer.isIdle)
        #expect(timer.elapsed(at: at(100)) == 0)
    }

    @Test func runningTimerCountsTimeSinceStart() {
        var timer = SessionTimer()
        timer.start(at: t0)
        #expect(timer.isRunning)
        #expect(timer.elapsed(at: at(90)) == 90)
    }

    @Test func pausedTimeIsNotCounted() {
        var timer = SessionTimer()
        timer.start(at: t0)
        timer.pause(at: at(60))           // 60 s written
        #expect(timer.isPaused)
        #expect(timer.elapsed(at: at(500)) == 60)

        timer.resume(at: at(300))         // 240 s break, not counted
        #expect(timer.elapsed(at: at(330)) == 90)
    }

    @Test func endReturnsSummaryAndResets() throws {
        var timer = SessionTimer()
        timer.start(at: t0)
        timer.pause(at: at(600))
        timer.resume(at: at(900))
        let ended = timer.end(at: at(1200))
        let session = try #require(ended)

        #expect(session.start == t0)
        #expect(session.end == at(1200))
        #expect(session.activeTime == 900)   // 600 + 300, the 300 s pause left out
        #expect(timer.isIdle)
        #expect(timer.elapsed(at: at(2000)) == 0)
    }

    @Test func endingWhilePausedKeepsCountedTime() throws {
        var timer = SessionTimer()
        timer.start(at: t0)
        timer.pause(at: at(120))
        let ended = timer.end(at: at(1000))
        let session = try #require(ended)
        #expect(session.activeTime == 120)
    }

    @Test func endingWithNoSessionReturnsNil() {
        var timer = SessionTimer()
        let ended = timer.end(at: t0)
        #expect(ended == nil)
    }

    @Test func buttonsInTheWrongStateDoNothing() {
        var timer = SessionTimer()
        timer.pause(at: t0)               // can't pause before starting
        timer.resume(at: t0)              // can't resume before starting
        #expect(timer.isIdle)

        timer.start(at: t0)
        timer.start(at: at(50))           // a second start doesn't restart the clock
        timer.resume(at: at(60))          // resume while running changes nothing
        #expect(timer.elapsed(at: at(100)) == 100)
    }

    @Test func clockGoingBackwardsNeverGivesNegativeTime() {
        var timer = SessionTimer()
        timer.start(at: at(100))
        #expect(timer.elapsed(at: at(50)) == 0)
    }
}
