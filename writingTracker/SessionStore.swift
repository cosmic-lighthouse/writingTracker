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

    /// - Parameter fileURL: where to keep the sessions. Tests pass a temporary file.
    init(fileURL: URL = SessionStore.defaultFileURL) {
        self.fileURL = fileURL
        load()
    }

    /// Inside the sandbox this resolves to
    /// ~/Library/Containers/<app id>/Data/Library/Application Support/writingTracker/sessions.json
    static var defaultFileURL: URL {
        URL.applicationSupportDirectory
            .appending(path: "writingTracker", directoryHint: .isDirectory)
            .appending(path: "sessions.json")
    }

    /// Add a finished session and save straight away.
    func add(_ session: CompletedSession) {
        sessions.append(session)
        save()
    }

    // MARK: - Loading and saving

    private func load() {
        // No file yet just means no sessions have been recorded.
        guard FileManager.default.fileExists(atPath: fileURL.path()) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            sessions = try SessionFile.decode(data)
        } catch {
            // Never write over a file we couldn't read: move it aside so nothing is lost.
            if moveDamagedFileAside() {
                problem = "Couldn't read saved sessions. The old file was kept beside the new one."
            } else {
                savingBlocked = true
                problem = "Couldn't read saved sessions, so new ones won't be saved."
            }
        }
    }

    private func save() {
        guard !savingBlocked else { return }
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
        } catch {
            problem = "Couldn't save the session."
        }
    }

    /// Renames an unreadable file to sessions-damaged-<time>.json. Returns true if it worked.
    private func moveDamagedFileAside() -> Bool {
        let stamp = Int(Date().timeIntervalSince1970)
        let damagedURL = fileURL.deletingLastPathComponent()
            .appending(path: "sessions-damaged-\(stamp).json")
        do {
            try FileManager.default.moveItem(at: fileURL, to: damagedURL)
            return true
        } catch {
            return false
        }
    }
}
