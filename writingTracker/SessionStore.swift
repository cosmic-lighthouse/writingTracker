import Foundation
import Observation

/// The layout of the sessions file on disk. The version number lets a later
/// version of the app recognise and upgrade older files.
struct SessionFile: Codable, Equatable {
    var version = 1
    var sessions: [CompletedSession]

    static func encode(_ sessions: [CompletedSession]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(SessionFile(sessions: sessions))
    }

    static func decode(_ data: Data) throws -> [CompletedSession] {
        try JSONDecoder().decode(SessionFile.self, from: data).sessions
    }
}

/// Keeps the list of finished sessions and saves it to a JSON file in the app's
/// own sandboxed Application Support folder. Nothing here touches the user's writing.
@Observable
final class SessionStore {
    /// Every saved session, oldest first.
    private(set) var sessions: [CompletedSession] = []

    /// A short message when loading or saving went wrong, for the menu to show.
    private(set) var problem: String?

    private let fileURL: URL

    /// True if an unreadable file couldn't be moved aside. Saving would then
    /// overwrite it, so saving is switched off for this run of the app.
    private var savingBlocked = false

    /// The session in progress, saved every minute so it survives the app being
    /// stopped without warning. Kept next to the sessions file.
    private var checkpointURL: URL {
        fileURL.deletingLastPathComponent().appending(path: "in-progress.json")
    }

    /// - Parameter fileURL: where to keep the sessions. Tests pass a temporary file.
    init(fileURL: URL = SessionStore.defaultFileURL) {
        self.fileURL = fileURL
        load()
        recoverCheckpoint()
    }

    /// Inside the sandbox this resolves to
    /// ~/Library/Containers/<app id>/Data/Library/Application Support/writingTracker/sessions.json
    static var defaultFileURL: URL {
        URL.applicationSupportDirectory
            .appending(path: "writingTracker", directoryHint: .isDirectory)
            .appending(path: "sessions.json")
    }

    /// Add a finished session and save straight away.
    /// Returns true if it reached the disk.
    @discardableResult
    func add(_ session: CompletedSession) -> Bool {
        sessions.append(session)
        return save()
    }

    // MARK: - The session in progress

    /// Save a snapshot of the session in progress, as if it ended now.
    func saveCheckpoint(_ session: CompletedSession) {
        guard !savingBlocked else { return }
        do {
            try FileManager.default.createDirectory(
                at: checkpointURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(session)
            try data.write(to: checkpointURL, options: .atomic)
        } catch {
            problem = "Couldn't save the session in progress."
        }
    }

    /// Remove the snapshot once the session has ended properly.
    func clearCheckpoint() {
        try? FileManager.default.removeItem(at: checkpointURL)
    }

    /// If the app was stopped mid-session, a snapshot is still here. Save it as a
    /// finished session (ending at its last snapshot), then remove it.
    private func recoverCheckpoint() {
        guard FileManager.default.fileExists(atPath: checkpointURL.path(percentEncoded: false)) else { return }
        do {
            let data = try Data(contentsOf: checkpointURL)
            let session = try JSONDecoder().decode(CompletedSession.self, from: data)
            // Only remove the snapshot once the session is safely in the sessions file.
            if session.activeTime <= 0 || add(session) {
                clearCheckpoint()
            }
        } catch {
            _ = moveAside(checkpointURL, as: "in-progress-damaged")
        }
    }

    // MARK: - Loading and saving

    private func load() {
        // No file yet just means no sessions have been recorded.
        // percentEncoded: false keeps spaces as spaces ("Application Support"),
        // otherwise FileManager looks for "Application%20Support" and finds nothing.
        guard FileManager.default.fileExists(atPath: fileURL.path(percentEncoded: false)) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            sessions = try SessionFile.decode(data)
        } catch {
            // Never write over a file we couldn't read: move it aside so nothing is lost.
            if moveAside(fileURL, as: "sessions-damaged") {
                problem = "Couldn't read saved sessions. The old file was kept beside the new one."
            } else {
                savingBlocked = true
                problem = "Couldn't read saved sessions, so new ones won't be saved."
            }
        }
    }

    @discardableResult
    private func save() -> Bool {
        guard !savingBlocked else { return false }
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try SessionFile.encode(sessions)
            // .atomic writes to a temporary file first, then swaps it in,
            // so a crash halfway through can't leave a half-written file.
            try data.write(to: fileURL, options: .atomic)
            problem = nil
            return true
        } catch {
            problem = "Couldn't save the session."
            return false
        }
    }

    /// Renames an unreadable file to <name>-<time>.json beside it. Returns true if it worked.
    private func moveAside(_ url: URL, as name: String) -> Bool {
        let stamp = Int(Date().timeIntervalSince1970)
        let keptURL = url.deletingLastPathComponent().appending(path: "\(name)-\(stamp).json")
        do {
            try FileManager.default.moveItem(at: url, to: keptURL)
            return true
        } catch {
            return false
        }
    }
}
