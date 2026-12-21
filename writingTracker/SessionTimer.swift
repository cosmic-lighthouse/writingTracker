import Foundation

/// A finished writing session: when it began and ended, and how much of that
/// time was actually spent writing (pauses left out).
/// `Codable` lets it be saved to and loaded from a JSON file.
struct CompletedSession: Equatable, Codable {
    let start: Date
    let end: Date
    let activeTime: TimeInterval
    /// The writing app used, if known. Sessions saved before this was added load as nil.
    var appName: String? = nil
    /// Prose or script, if known.
    var kind: WritingKind? = nil
}

/// The rules of a hand-operated session timer, kept free of any UI so they can be tested.
///
/// Rather than adding one second on every tick, the timer remembers *when* things
/// happened and works out the elapsed time from those dates. That keeps it accurate
/// even if the Mac sleeps or the app is busy for a moment.
struct SessionTimer: Equatable {
    enum State: Equatable {
        /// No session yet (or the last one has ended).
        case idle
        /// Writing time is being counted, starting from the given moment.
        case running(since: Date)
        /// The session is open but time is not being counted.
        case paused
    }

    private(set) var state: State = .idle

    /// When the current session first started, or nil when idle.
    private(set) var sessionStart: Date?

    /// Time already counted from earlier running stretches (before the latest pause).
    private(set) var banked: TimeInterval = 0

    var isRunning: Bool {
        if case .running = state { return true }
        return false
    }

    var isPaused: Bool { state == .paused }
    var isIdle: Bool { state == .idle }

    /// Begin a new session. Does nothing if one is already open.
    mutating func start(at date: Date) {
        guard state == .idle else { return }
        sessionStart = date
        banked = 0
        state = .running(since: date)
    }

    /// Stop counting time, keeping what has been counted so far.
    mutating func pause(at date: Date) {
        guard case .running(let since) = state else { return }
        banked += max(0, date.timeIntervalSince(since))
        state = .paused
    }

    /// Carry on counting after a pause.
    mutating func resume(at date: Date) {
        guard state == .paused else { return }
        state = .running(since: date)
    }

    /// Close the session and hand back a summary. Returns nil if no session was open.
    mutating func end(at date: Date) -> CompletedSession? {
        guard let start = sessionStart, state != .idle else { return nil }
        let total = elapsed(at: date)
        state = .idle
        sessionStart = nil
        banked = 0
        return CompletedSession(start: start, end: date, activeTime: total)
    }

    /// Writing time counted so far, as of the given moment.
    func elapsed(at date: Date) -> TimeInterval {
        switch state {
        case .idle:
            return 0
        case .paused:
            return banked
        case .running(let since):
            return banked + max(0, date.timeIntervalSince(since))
        }
    }
}
