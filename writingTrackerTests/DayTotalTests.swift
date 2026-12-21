import Foundation
import Testing
@testable import writingTracker

/// Tests for Josh's `totalSeconds(for:onSameDayAs:)` in DayTotal.swift.
@MainActor
struct DayTotalTests {
    /// A date on 21 December 2026 at the given hour and minute, in this Mac's time zone.
    func dec21(_ hour: Int, _ minute: Int = 0) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: hour, minute: minute))!
    }

    /// A session starting at `start` with the given writing time.
    /// The end is set 10 minutes later than the writing time, as if there was a pause.
    func session(_ start: Date, active: TimeInterval) -> CompletedSession {
        CompletedSession(start: start, end: start.addingTimeInterval(active + 600), activeTime: active)
    }

    @Test func noSessionsMeansZero() {
        #expect(totalSeconds(for: [], onSameDayAs: dec21(12)) == 0)
    }

    @Test func addsUpSessionsFromTheSameDay() {
        let sessions = [
            session(dec21(9), active: 600),
            session(dec21(20, 30), active: 1200),
        ]
        #expect(totalSeconds(for: sessions, onSameDayAs: dec21(23)) == 1800)
    }

    @Test func skipsSessionsFromOtherDays() {
        let dayBefore = dec21(9).addingTimeInterval(-24 * 60 * 60)
        let dayAfter = dec21(9).addingTimeInterval(24 * 60 * 60)
        let sessions = [
            session(dayBefore, active: 900),
            session(dec21(9), active: 600),
            session(dayAfter, active: 300),
        ]
        #expect(totalSeconds(for: sessions, onSameDayAs: dec21(12)) == 600)
    }

    @Test func usesWritingTimeNotStartToEnd() {
        // end - start would be 1200 here; only the 600 s of writing should count.
        let sessions = [session(dec21(10), active: 600)]
        #expect(totalSeconds(for: sessions, onSameDayAs: dec21(10)) == 600)
    }
}
