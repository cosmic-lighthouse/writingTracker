import Foundation
import Testing
@testable import writingTracker

/// Tests for what idle detection does to the timer.
@MainActor
struct IdleActionTests {
    let running = SessionTimer.State.running(since: Date(timeIntervalSinceReferenceDate: 0))

    @Test func idleWhileRunningPauses() {
        #expect(idleAction(state: running, pausedForIdle: false, isIdle: true, writingAppInFront: true) == .pause)
    }

    @Test func activeWhileRunningChangesNothing() {
        #expect(idleAction(state: running, pausedForIdle: false, isIdle: false, writingAppInFront: true) == nil)
    }

    @Test func inputBackInAWritingAppResumesAnIdlePause() {
        #expect(idleAction(state: .paused, pausedForIdle: true, isIdle: false, writingAppInFront: true) == .resume)
    }

    @Test func inputBackInAnotherAppStaysPaused() {
        #expect(idleAction(state: .paused, pausedForIdle: true, isIdle: false, writingAppInFront: false) == nil)
    }

    @Test func otherPausesAreNotResumedByInput() {
        // A pause from the user or from switching apps isn't idle detection's to undo.
        #expect(idleAction(state: .paused, pausedForIdle: false, isIdle: false, writingAppInFront: true) == nil)
    }

    @Test func noSessionMeansNothingToDo() {
        #expect(idleAction(state: .idle, pausedForIdle: false, isIdle: true, writingAppInFront: true) == nil)
    }

    @Test func backDatedPauseLeavesIdleTimeOut() {
        // Writing from 0 s; last key press at 600 s; idle noticed at 780 s.
        var timer = SessionTimer()
        timer.start(at: Date(timeIntervalSinceReferenceDate: 0))
        timer.pause(at: Date(timeIntervalSinceReferenceDate: 600))
        #expect(timer.elapsed(at: Date(timeIntervalSinceReferenceDate: 780)) == 600)
    }
}
