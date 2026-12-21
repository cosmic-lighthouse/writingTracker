import Foundation
import Testing
@testable import writingTracker

/// Tests for Josh's `shouldPauseForIdle(idleSeconds:limitMinutes:)` in IdleRules.swift.
@MainActor
struct IdleRulesTests {
    @Test func shortBreakIsNotIdle() {
        #expect(shouldPauseForIdle(idleSeconds: 60, limitMinutes: 3) == false)
    }

    @Test func justUnderTheLimitIsNotIdle() {
        #expect(shouldPauseForIdle(idleSeconds: 179, limitMinutes: 3) == false)
    }

    @Test func exactlyTheLimitIsIdle() {
        #expect(shouldPauseForIdle(idleSeconds: 180, limitMinutes: 3) == true)
    }

    @Test func wellOverTheLimitIsIdle() {
        #expect(shouldPauseForIdle(idleSeconds: 600, limitMinutes: 3) == true)
    }

    @Test func minutesAreNotSeconds() {
        // 10 seconds is not idle with a 1-minute limit (that would be 60 s).
        #expect(shouldPauseForIdle(idleSeconds: 10, limitMinutes: 1) == false)
        #expect(shouldPauseForIdle(idleSeconds: 60, limitMinutes: 1) == true)
    }

    @Test func longerLimitsWork() {
        #expect(shouldPauseForIdle(idleSeconds: 14 * 60, limitMinutes: 15) == false)
        #expect(shouldPauseForIdle(idleSeconds: 15 * 60, limitMinutes: 15) == true)
    }
}
