import Foundation

// ============================================================================
// JOSH'S PIECE (PLAN.md, learning piece 5): one total per day, for the chart.
//
// Goal: given every session and a list of days, return a list of totals,
// one per day, IN THE SAME ORDER as `days`.
//
// You already wrote the hard part: totalSeconds(for:onSameDayAs:) in DayTotal.swift
// works out the total for ONE day. Call it once for each day, and collect the answers.
//
// Example: days = [Mon, Tue, Wed]
//   -> [Mon's total, Tue's total, Wed's total]     e.g. [1800, 0, 600]
//
// Tests: writingTrackerTests/StatsTests.swift. They fail until this works.
// ============================================================================

/// The total writing time of each day in `days`, in the same order.
func dailyTotals(for sessions: [CompletedSession], on days: [Date]) -> [TimeInterval] {
    var totals: [TimeInterval] = []
    for day in days {
        totals.append(totalSeconds(for: sessions, onSameDayAs: day))
    }
    return totals
}

// MARK: - Claude's part

/// The start (midnight) of each of the last 7 days, oldest first, ending with `day`.
func lastSevenDays(endingOn day: Date, calendar: Calendar = .current) -> [Date] {
    let today = calendar.startOfDay(for: day)
    return (0..<7).reversed().compactMap { daysAgo in
        calendar.date(byAdding: .day, value: -daysAgo, to: today)
    }
}
