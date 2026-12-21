import Foundation

/// The two kinds of writing the app tracks, each with its own colour (see Theme).
enum WritingKind: String, Codable {
    case prose
    case script
}

/// An app the tracker knows how to follow.
struct WritingApp: Equatable {
    /// The app's unique ID on macOS, such as "md.obsidian". Names can change; IDs don't.
    let bundleID: String
    let name: String
    let kind: WritingKind
}

/// The writing apps tracked in Step 1. More come in Step 4.
let knownWritingApps: [WritingApp] = [
    WritingApp(bundleID: "fi.KAPITAN.Beat", name: "Beat", kind: .script),
    WritingApp(bundleID: "md.obsidian", name: "Obsidian", kind: .prose),
    WritingApp(bundleID: "pro.writer.mac", name: "iA Writer", kind: .prose),
]

// ============================================================================
// JOSH'S PIECE: find a writing app by its ID.
//
// Goal: look through `apps` for the one whose `bundleID` matches `bundleID`.
//   - Found it?  Return that app.
//   - Not there? Return nil  (Swift's "nothing", a bit like `undefined`).
//
// Examples, using knownWritingApps:
//   "md.obsidian"        -> the Obsidian WritingApp
//   "com.apple.Safari"   -> nil  (Safari isn't a writing app)
//
// The `?` in `-> WritingApp?` means "a WritingApp, or nil". That's called an
// optional. Swift won't let anyone use the result without checking for nil.
//
// Tests: writingTrackerTests/WritingAppTests.swift. They fail until this works.
// ============================================================================

/// The writing app with the given ID, or nil if it isn't one of `apps`.
func writingApp(withBundleID bundleID: String, in apps: [WritingApp]) -> WritingApp? {
    for app in apps {
        if app.bundleID ==  bundleID {
            return app 
        }
    }
    return nil
}




