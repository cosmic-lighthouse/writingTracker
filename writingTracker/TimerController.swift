import Foundation
import Observation

/// Connects the plain `SessionTimer` to the passing of real time, so the views
/// can show a live clock. Views read from this; they never do time maths themselves.
@Observable
final class TimerController {
    /// Where finished sessions are saved.
    let store: SessionStore

    private(set) var timer = SessionTimer()

    /// The current moment, refreshed once a second while a session is running.
    /// Views read this, so updating it is what makes the display tick.
    private(set) var now = Date()

    /// The most recently ended session, shown as a summary in the menu.
    private(set) var lastSession: CompletedSession?

    /// The background loop that refreshes `now`. Only alive while running.
    private var tickTask: Task<Void, Never>?

    var elapsed: TimeInterval { timer.elapsed(at: now) }

    /// Today's saved writing time plus the session in progress.
    var todayTotal: TimeInterval {
        totalSeconds(for: store.sessions, onSameDayAs: now) + elapsed
    }

    init(store: SessionStore) {
        self.store = store
    }

    func start() {
        now = Date()
        lastSession = nil
        timer.start(at: now)
        startTicking()
    }

    func pause() {
        now = Date()
        timer.pause(at: now)
        stopTicking()
    }

    func resume() {
        now = Date()
        timer.resume(at: now)
        startTicking()
    }

    func end() {
        now = Date()
        lastSession = timer.end(at: now)
        if let lastSession {
            store.add(lastSession)
        }
        stopTicking()
    }

    // MARK: - Ticking

    private func startTicking() {
        stopTicking()
        tickTask = Task { [weak self] in
            // Wake once a second until the task is cancelled by pause or end.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                self?.now = Date()
            }
        }
    }

    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
    }
}
