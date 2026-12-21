import Foundation
import Testing
@testable import writingTracker

/// Tests for the stats calculations. `dailyTotals` is Josh's; `lastSevenDays` is Claude's.
@MainActor
struct StatsTests {
    /// Midnight at the start of the given day in December 2026, in this Mac's time zone.
    func dec(_ day: Int, hour: Int = 0) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    func session(_ start: Date, active: TimeInterval) -> CompletedSession {
        CompletedSession(start: start, end: start.addingTimeInterval(active), activeTime: active)
    }

    // MARK: Josh's dailyTotals

    @Test func oneTotalPerDayInTheSameOrder() {
        let sessions = [
            session(dec(19, hour: 9), active: 600),
            session(dec(19, hour: 20), active: 1200),
            session(dec(21, hour: 10), active: 300),
        ]
        let totals = dailyTotals(for: sessions, on: [dec(19), dec(20), dec(21)])
        #expect(totals == [1800, 0, 300])
    }

    @Test func noDaysGivesAnEmptyList() {
        #expect(dailyTotals(for: [session(dec(19), active: 600)], on: []) == [])
    }

    @Test func noSessionsGivesZeroForEveryDay() {
        #expect(dailyTotals(for: [], on: [dec(19), dec(20)]) == [0, 0])
    }

    // MARK: Claude's roundedMinutes

    @Test func minutesRoundToTheNearest() {
        #expect(roundedMinutes(108) == 2)   // 1 min 48 s
        #expect(roundedMinutes(89) == 1)    // 1 min 29 s
        #expect(roundedMinutes(90) == 2)    // exactly half rounds up
        #expect(roundedMinutes(20) == 0)
        #expect(roundedMinutes(0) == 0)
    }

    // MARK: Claude's lastSevenDays

    @Test func lastSevenDaysEndsTodayOldestFirst() {
        let days = lastSevenDays(endingOn: dec(21, hour: 15))
        #expect(days.count == 7)
        #expect(days.first == dec(15))
        #expect(days.last == dec(21))
    }
}
