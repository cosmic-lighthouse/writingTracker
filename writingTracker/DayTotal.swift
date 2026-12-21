import Foundation

// ============================================================================
// JOSH'S PIECE: add up the writing time for one day.
//
// Goal: given every saved session and a moment in a day, return the total
// writing time (in seconds) of the sessions that STARTED on that same day.
//
// Use each session's `activeTime`, not end minus start: activeTime already
// leaves out the pauses.
//
// Example: sessions starting today with activeTime 600 and 1200, plus one
// from yesterday with 900  ->  1800  (the yesterday one is skipped)
//
// Tests: writingTrackerTests/DayTotalTests.swift. They fail until this works.
// Press ⌘U to run them. Ask Claude to review it when done.
// ============================================================================

/// Total writing time, in seconds, of the sessions that started on the same day as `day`
func totalSeconds(for sessions: [CompletedSession], onSameDayAs day: Date) -> TimeInterval {
    var total: TimeInterval = 0
    for session in sessions {
        if Calendar.current.isDate(session.start, inSameDayAs: day) {
            total += session.activeTime
        }
    }
    return total
}

