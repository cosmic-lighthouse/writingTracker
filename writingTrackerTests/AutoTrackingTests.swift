import Foundation
import Testing
@testable import writingTracker

/// Tests for the automatic start / pause / resume rules.
@MainActor
struct AutoTrackingTests {
    let running = SessionTimer.State.running(since: Date(timeIntervalSinceReferenceDate: 0))

    @Test func writingAppStartsASessionWhenIdle() {
        #expect(autoAction(state: .idle, pausedByUser: false, writingAppInFront: true) == .start)
    }

    @Test func writingAppResumesAnAutomaticPause() {
        #expect(autoAction(state: .paused, pausedByUser: false, writingAppInFront: true) == .resume)
    }

    @Test func writingAppDoesNotResumeAPauseTheUserChose() {
        #expect(autoAction(state: .paused, pausedByUser: true, writingAppInFront: true) == nil)
    }

    @Test func writingAppLeavesARunningSessionAlone() {
        #expect(autoAction(state: running, pausedByUser: false, writingAppInFront: true) == nil)
    }

    @Test func otherAppPausesARunningSession() {
        #expect(autoAction(state: running, pausedByUser: false, writingAppInFront: false) == .pause)
    }

    @Test func otherAppNeverStartsOrResumes() {
        #expect(autoAction(state: .idle, pausedByUser: false, writingAppInFront: false) == nil)
        #expect(autoAction(state: .paused, pausedByUser: false, writingAppInFront: false) == nil)
    }
}
