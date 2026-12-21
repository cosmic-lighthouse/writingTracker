import Foundation

/// Something the timer should do on its own when the front app changes.
enum AutoAction: Equatable {
    case start
    case resume
    case pause
}

/// The rules for automatic tracking, kept apart from the UI so they can be tested.
///
/// - A writing app comes to the front: start a new session, or resume one that
///   was paused automatically. A session the user paused by hand stays paused.
/// - Any other app comes to the front: pause a running session.
///
/// Returns nil when nothing should change.
func autoAction(
    state: SessionTimer.State,
    pausedByUser: Bool,
    writingAppInFront: Bool
) -> AutoAction? {
    if writingAppInFront {
        switch state {
        case .idle: return .start
        case .paused: return pausedByUser ? nil : .resume
        case .running: return nil
        }
    } else {
        if case .running = state { return .pause }
        return nil
    }
}
