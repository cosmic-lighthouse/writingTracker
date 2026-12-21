import CoreGraphics
import Foundation

// ============================================================================
// JOSH'S PIECE (PLAN.md, learning piece 3): should the session pause for idle?
//
// Goal: return true if you've been idle for at least the limit, false if not.
//
//   idleSeconds  - seconds since your last key press, mouse move or click
//   limitMinutes - the limit chosen in the menu, in MINUTES (1 to 15)
//
// Examples with a 3-minute limit:
//   idle  60 s   -> false  (only 1 minute)
//   idle 179 s   -> false  (just under 3 minutes)
//   idle 180 s   -> true   (exactly 3 minutes counts as idle)
//   idle 600 s   -> true
//
// Watch out: one number is in seconds, the other in minutes.
// And `limitMinutes` is an Int while `idleSeconds` is a TimeInterval (a Double).
// Swift won't compare or multiply those directly: TimeInterval(someInt) turns an Int into one.
//
// Tests: writingTrackerTests/IdleRulesTests.swift. They fail until this works.
// ============================================================================

/// True when the user has been idle for at least `limitMinutes`.
func shouldPauseForIdle(idleSeconds: TimeInterval, limitMinutes: Int) -> Bool {
    // TODO(Josh): replace this placeholder with the real version.
    return false
}

// MARK: - Claude's part

/// What idle detection should do to the timer, if anything.
///
/// - Running and idle: pause.
/// - Paused *because of idle*, input is back, and a writing app is in front: resume.
///
/// Returns nil when nothing should change.
func idleAction(
    state: SessionTimer.State,
    pausedForIdle: Bool,
    isIdle: Bool,
    writingAppInFront: Bool
) -> AutoAction? {
    switch state {
    case .running:
        return isIdle ? .pause : nil
    case .paused:
        return pausedForIdle && !isIdle && writingAppInFront ? .resume : nil
    case .idle:
        return nil
    }
}

/// Seconds since the last keyboard, mouse or trackpad input anywhere on the Mac.
/// This only reports *how long ago*, never what was typed, and needs no permission.
func secondsSinceLastInput() -> TimeInterval {
    // ~0 (all bits set) is Apple's "any input event" type.
    guard let anyInput = CGEventType(rawValue: ~0) else { return 0 }
    return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
}
