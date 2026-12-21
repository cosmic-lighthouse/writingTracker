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

    /// True when the session was paused because nobody touched the keyboard or mouse.
    private(set) var pausedForIdle = false

    /// Minutes without input before a session pauses. Remembered between launches.
    /// The menu's stepper keeps it within `idleLimitRange`.
    var idleLimitMinutes: Int = TimerController.savedIdleLimit() {
        didSet { UserDefaults.standard.set(idleLimitMinutes, forKey: Self.idleLimitKey) }
    }

    static let idleLimitRange = 1...15

    private static let idleLimitKey = "idleLimitMinutes"

    private static func savedIdleLimit() -> Int {
        let saved = UserDefaults.standard.integer(forKey: idleLimitKey)   // 0 if never saved
        return idleLimitRange.contains(saved) ? saved : 3
    }

    /// The writing app the current session is in, saved with the session when it ends.
    @ObservationIgnored private var sessionApp: WritingApp?

    /// The loop that checks for idle every few seconds.
    @ObservationIgnored private var idleTask: Task<Void, Never>?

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
            startWatchingIdle()
        }
    }

    // MARK: - Buttons (the user's own choices)

    func start() {
        pausedByUser = false
        begin()
    }

    func pause() {
        halt()
        pausedByUser = true
    }

    func resume() {
        pausedByUser = false
        carryOn()
    }

    func end() {
        pausedByUser = false
        now = Date()
        if var session = timer.end(at: now) {
            session.appName = sessionApp?.name
            session.kind = sessionApp?.kind
            lastSession = session
            // The session is safely saved, so its in-progress snapshot can go.
            if store.add(session) {
                store.clearCheckpoint()
            }
        }
        sessionApp = nil
        lastCheckpoint = nil
        stopTicking()
    }

    /// The panel's Quit button: save any open session, then close the app.
    func quit() {
        if !timer.isIdle {
            end()
        }
        NSApplication.shared.terminate(nil)
    }

    // MARK: - Timer changes shared by buttons and automatic tracking

    private func begin() {
        now = Date()
        lastSession = nil
        sessionApp = frontWritingApp
        pausedForIdle = false
        timer.start(at: now)
        startTicking()
    }

    /// Pause the timer. `stoppedAt` can be in the past, so idle time isn't counted.
    private func halt(stoppedAt: Date = Date()) {
        now = Date()
        pausedForIdle = false
        timer.pause(at: stoppedAt)
        stopTicking()
        saveCheckpoint()
    }

    // MARK: - Auto-save

    /// When the session in progress was last saved as a snapshot.
    @ObservationIgnored private var lastCheckpoint: Date?

    /// How often the session in progress is saved while running.
    private static let checkpointInterval: TimeInterval = 60

    /// Save the open session as a snapshot, so it survives the app being stopped
    /// without warning (Xcode's Stop button, a crash, a power cut).
    private func saveCheckpoint() {
        guard let start = timer.sessionStart else { return }
        store.saveCheckpoint(CompletedSession(
            start: start,
            end: now,
            activeTime: elapsed,
            appName: sessionApp?.name,
            kind: sessionApp?.kind
        ))
        lastCheckpoint = now
    }

    /// Called every second while running: refresh the clock, and save a snapshot once a minute.
    private func tick() {
        now = Date()
        let sinceLast = lastCheckpoint.map { now.timeIntervalSince($0) } ?? .infinity
        if sinceLast >= Self.checkpointInterval {
            saveCheckpoint()
        }
    }

    private func carryOn() {
        now = Date()
        pausedForIdle = false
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
        // Remember the writing app this session was in, for the stats.
        if timer.isRunning, let app = frontWritingApp {
            sessionApp = app
        }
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

    // MARK: - Idle detection

    private func startWatchingIdle() {
        idleTask = Task { [weak self] in
            // Every few seconds is plenty: the pause is back-dated to the
            // moment input stopped, so checking more often wouldn't be more accurate.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                self?.checkIdle()
            }
        }
    }

    private func checkIdle() {
        guard autoTrack else { return }
        let idleSeconds = secondsSinceLastInput()
        let action = idleAction(
            state: timer.state,
            pausedForIdle: pausedForIdle,
            isIdle: shouldPauseForIdle(idleSeconds: idleSeconds, limitMinutes: idleLimitMinutes),
            writingAppInFront: frontWritingApp != nil
        )
        switch action {
        case .pause:
            // Stop the clock at the last key press or mouse move, not now.
            halt(stoppedAt: Date().addingTimeInterval(-idleSeconds))
            pausedForIdle = true
        case .resume:
            carryOn()
        case .start, nil:
            break
        }
    }

    // MARK: - Ticking

    private func startTicking() {
        stopTicking()
        tickTask = Task { [weak self] in
            // Wake once a second until the task is cancelled by pause or end.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                self?.tick()
            }
        }
    }

    private func stopTicking() {
        tickTask?.cancel()
        tickTask = nil
    }
}
