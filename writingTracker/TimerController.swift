import AppKit
import Observation

/// Connects the plain `SessionTimer` to the passing of real time and to the app
/// in front, so the views can show a live clock. Views read from this; they
/// never do time maths themselves.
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

    /// When on, sessions start, pause and resume as writing apps come and go.
    var autoTrack = true {
        didSet { if autoTrack { applyAutoRules() } }
    }

    /// The writing app currently in front, or nil if another app is.
    private(set) var frontWritingApp: WritingApp?

    /// True when the user pressed Pause, so automatic tracking won't resume by itself.
    private(set) var pausedByUser = false

    /// The background loop that refreshes `now`. Only alive while running.
    @ObservationIgnored private var tickTask: Task<Void, Never>?

    /// Keeps the "app came to the front" subscription alive.
    @ObservationIgnored private var frontAppObservation: NotificationCenter.ObservationToken?

    var elapsed: TimeInterval { timer.elapsed(at: now) }

    /// Today's saved writing time plus the session in progress.
    var todayTotal: TimeInterval {
        totalSeconds(for: store.sessions, onSameDayAs: now) + elapsed
    }

    /// - Parameter watchFrontApp: false for previews, which shouldn't react to real apps.
    init(store: SessionStore, watchFrontApp: Bool = true) {
        self.store = store
        if watchFrontApp {
            startWatchingFrontApp()
        }
    }

    // MARK: - Buttons (the user's own choices)

    func start() {
        pausedByUser = false
        begin()
    }

    func pause() {
        pausedByUser = true
        halt()
    }

    func resume() {
        pausedByUser = false
        carryOn()
    }

    func end() {
        pausedByUser = false
        now = Date()
        lastSession = timer.end(at: now)
        if let lastSession {
            store.add(lastSession)
        }
        stopTicking()
    }

    // MARK: - Timer changes shared by buttons and automatic tracking

    private func begin() {
        now = Date()
        lastSession = nil
        timer.start(at: now)
        startTicking()
    }

    private func halt() {
        now = Date()
        timer.pause(at: now)
        stopTicking()
    }

    private func carryOn() {
        now = Date()
        timer.resume(at: now)
        startTicking()
    }

    // MARK: - Automatic tracking

    private func startWatchingFrontApp() {
        let workspace = NSWorkspace.shared
        if let app = workspace.frontmostApplication {
            frontAppChanged(to: app)
        }
        // macOS sends this message every time a different app comes to the front.
        frontAppObservation = workspace.notificationCenter.addObserver(
            of: workspace,
            for: NSWorkspace.DidActivateApplicationMessage.self
        ) { [weak self] message in
            self?.frontAppChanged(to: message.application)
        }
    }

    private func frontAppChanged(to app: NSRunningApplication) {
        // Opening our own menu panel brings this app to the front. Ignore that,
        // so checking the time doesn't pause the session.
        guard app.bundleIdentifier != Bundle.main.bundleIdentifier else { return }

        if let bundleID = app.bundleIdentifier {
            frontWritingApp = writingApp(withBundleID: bundleID, in: knownWritingApps)
        } else {
            frontWritingApp = nil
        }
        applyAutoRules()
    }

    private func applyAutoRules() {
        guard autoTrack else { return }
        let action = autoAction(
            state: timer.state,
            pausedByUser: pausedByUser,
            writingAppInFront: frontWritingApp != nil
        )
        switch action {
        case .start: begin()
        case .resume: carryOn()
        case .pause: halt()
        case nil: break
        }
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
