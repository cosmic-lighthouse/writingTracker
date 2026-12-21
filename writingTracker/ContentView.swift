import SwiftUI

/// The panel that drops down from the menu bar icon.
struct ContentView: View {
    /// @Bindable lets controls such as the Toggle change the controller's settings.
    @Bindable var controller: TimerController

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 16) {
            Text(clockText(controller.elapsed))
                .font(Theme.typewriter(size: 34))
                .monospacedDigit()
                .foregroundStyle(controller.timer.isPaused ? Theme.text.opacity(0.5) : Theme.text)

            Text(statusText)
                .font(.callout)
                .foregroundStyle(Theme.text.opacity(0.7))

            buttons

            Divider().overlay(Theme.text.opacity(0.2))

            VStack(spacing: 4) {
                if let session = controller.lastSession {
                    Text("Last session: \(durationText(minutes: Int(session.activeTime / 60)))")
                }
                Text("Today: \(durationText(minutes: Int(controller.todayTotal / 60)))")
            }
            .font(.callout)
            .foregroundStyle(Theme.accent)

            Button("Open Stats…") {
                openWindow(id: "stats")
                // A menu bar app isn't brought forward automatically, so do it here.
                NSApplication.shared.activate()
            }
            .controlSize(.small)

            if let problem = controller.store.problem {
                Text(problem)
                    .font(.caption)
                    .foregroundStyle(Theme.script)
                    .multilineTextAlignment(.center)
            }

            Divider().overlay(Theme.text.opacity(0.2))

            Toggle("Track writing apps automatically", isOn: $controller.autoTrack)
                .toggleStyle(.switch)
                .controlSize(.small)
                .font(.callout)
                .foregroundStyle(Theme.text)
                .tint(Theme.accent)

            Stepper(
                "Pause after \(controller.idleLimitMinutes) min idle",
                value: $controller.idleLimitMinutes,
                in: TimerController.idleLimitRange
            )
            .controlSize(.small)
            .font(.callout)
            .foregroundStyle(controller.autoTrack ? Theme.text : Theme.text.opacity(0.4))
            .disabled(!controller.autoTrack)

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.text.opacity(0.7))
            .keyboardShortcut("q")
        }
        .padding(20)
        .frame(width: 260)
        .background(Theme.background)
    }

    private var statusText: String {
        switch controller.timer.state {
        case .idle:
            return "Not writing"
        case .running:
            if let app = controller.frontWritingApp {
                return "Writing in \(app.name)"
            }
            return "Writing"
        case .paused:
            if controller.pausedByUser { return "Paused" }
            if controller.pausedForIdle { return "Paused: idle (that time isn't counted)" }
            return "Paused: away from writing apps"
        }
    }

    /// Shows only the buttons that make sense for the current state.
    @ViewBuilder
    private var buttons: some View {
        HStack(spacing: 10) {
            switch controller.timer.state {
            case .idle:
                Button("Start", action: controller.start)
                    .keyboardShortcut(.defaultAction)
            case .running:
                Button("Pause", action: controller.pause)
                Button("End", action: controller.end)
            case .paused:
                Button("Resume", action: controller.resume)
                    .keyboardShortcut(.defaultAction)
                Button("End", action: controller.end)
            }
        }
        .tint(Theme.accent)
        .controlSize(.large)
    }
}

#Preview {
    // The preview uses a throwaway file so it never touches real sessions.
    ContentView(controller: TimerController(
        store: SessionStore(fileURL: URL.temporaryDirectory.appending(path: "preview-sessions.json")),
        watchFrontApp: false
    ))
}
