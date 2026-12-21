import Foundation
import Testing
@testable import writingTracker

/// Tests for saving and loading sessions. Each test uses its own temporary
/// folder, so real sessions are never touched.
@MainActor
struct SessionStoreTests {
    // The space matters: the real folder is "Application Support", and a space
    // in the path once stopped saved sessions from loading.
    let folder = URL.temporaryDirectory.appending(path: "Session Store Tests-\(UUID().uuidString)")
    var fileURL: URL { folder.appending(path: "sessions.json") }

    func session(startingAt seconds: TimeInterval, active: TimeInterval) -> CompletedSession {
        let start = Date(timeIntervalSinceReferenceDate: seconds)
        return CompletedSession(start: start, end: start.addingTimeInterval(active + 60), activeTime: active)
    }

    @Test func noFileMeansNoSessionsAndNoProblem() {
        let store = SessionStore(fileURL: fileURL)
        #expect(store.sessions.isEmpty)
        #expect(store.problem == nil)
    }

    @Test func savedSessionsComeBackAfterRestart() {
        let first = SessionStore(fileURL: fileURL)
        first.add(session(startingAt: 0, active: 600))
        first.add(session(startingAt: 5000, active: 1200))

        // A new store on the same file is like the app starting again.
        let second = SessionStore(fileURL: fileURL)
        #expect(second.sessions == first.sessions)
        #expect(second.sessions.count == 2)
        #expect(second.problem == nil)
    }

    @Test func damagedFileIsKeptAsideNotOverwritten() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("this is not json".utf8).write(to: fileURL)

        let store = SessionStore(fileURL: fileURL)
        #expect(store.sessions.isEmpty)
        #expect(store.problem != nil)

        // The unreadable file has been renamed, with its contents intact.
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
        let damagedName = try #require(names.first { $0.hasPrefix("sessions-damaged-") })
        let kept = try String(contentsOf: folder.appending(path: damagedName), encoding: .utf8)
        #expect(kept == "this is not json")

        // New sessions save to a fresh file.
        store.add(session(startingAt: 0, active: 300))
        #expect(SessionStore(fileURL: fileURL).sessions.count == 1)
    }

    // MARK: Auto-save of the session in progress

    @Test func unfinishedSessionIsRecoveredOnNextLaunch() {
        let first = SessionStore(fileURL: fileURL)
        var snapshot = session(startingAt: 0, active: 900)
        snapshot.appName = "Beat"
        first.saveCheckpoint(snapshot)
        // The app is stopped here without End being pressed.

        let second = SessionStore(fileURL: fileURL)
        #expect(second.sessions == [snapshot])

        // It's recovered once, not again on every launch.
        let third = SessionStore(fileURL: fileURL)
        #expect(third.sessions.count == 1)
    }

    @Test func clearedSnapshotIsNotRecovered() {
        let first = SessionStore(fileURL: fileURL)
        first.saveCheckpoint(session(startingAt: 0, active: 900))
        first.clearCheckpoint()   // what End does after saving

        #expect(SessionStore(fileURL: fileURL).sessions.isEmpty)
    }

    @Test func emptySnapshotIsDiscarded() {
        let first = SessionStore(fileURL: fileURL)
        first.saveCheckpoint(session(startingAt: 0, active: 0))
        #expect(SessionStore(fileURL: fileURL).sessions.isEmpty)
    }

    @Test func recoveryAddsToExistingSessions() {
        let first = SessionStore(fileURL: fileURL)
        first.add(session(startingAt: 0, active: 600))
        first.saveCheckpoint(session(startingAt: 5000, active: 300))

        let second = SessionStore(fileURL: fileURL)
        #expect(second.sessions.map(\.activeTime) == [600, 300])
    }

    @Test func damagedSnapshotIsKeptAsideAndSessionsAreSafe() throws {
        let first = SessionStore(fileURL: fileURL)
        first.add(session(startingAt: 0, active: 600))
        try Data("not json".utf8).write(to: folder.appending(path: "in-progress.json"))

        let second = SessionStore(fileURL: fileURL)
        #expect(second.sessions.count == 1)
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
        #expect(names.contains { $0.hasPrefix("in-progress-damaged-") })
        #expect(!names.contains("in-progress.json"))
    }

    @Test func olderFilesWithoutAppNamesStillLoad() throws {
        // The file layout from before sessions remembered their app.
        let old = #"{"sessions":[{"activeTime":600,"end":700,"start":0}],"version":1}"#
        let sessions = try SessionFile.decode(Data(old.utf8))
        #expect(sessions.count == 1)
        #expect(sessions[0].activeTime == 600)
        #expect(sessions[0].appName == nil)
        #expect(sessions[0].kind == nil)
    }

    @Test func fileRoundTripKeepsEveryField() throws {
        let sessions = [session(startingAt: 123.456, active: 789.5)]
        let data = try SessionFile.encode(sessions)
        #expect(try SessionFile.decode(data) == sessions)
    }
}
