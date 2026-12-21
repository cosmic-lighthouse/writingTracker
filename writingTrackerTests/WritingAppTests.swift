import Foundation
import Testing
@testable import writingTracker

/// Tests for Josh's `writingApp(withBundleID:in:)` in WritingApps.swift.
@MainActor
struct WritingAppTests {
    @Test func findsObsidian() {
        let found = writingApp(withBundleID: "md.obsidian", in: knownWritingApps)
        #expect(found?.name == "Obsidian")
        #expect(found?.kind == .prose)
    }

    @Test func findsBeatAsAScriptApp() {
        let found = writingApp(withBundleID: "fi.KAPITAN.Beat", in: knownWritingApps)
        #expect(found?.name == "Beat")
        #expect(found?.kind == .script)
    }

    @Test func otherAppsGiveNil() {
        #expect(writingApp(withBundleID: "com.apple.Safari", in: knownWritingApps) == nil)
    }

    @Test func emptyListGivesNil() {
        #expect(writingApp(withBundleID: "md.obsidian", in: []) == nil)
    }

    @Test func idMustMatchExactly() {
        // IDs are exact: a similar-looking ID is a different app.
        #expect(writingApp(withBundleID: "md.obsidian.helper", in: knownWritingApps) == nil)
    }
}
