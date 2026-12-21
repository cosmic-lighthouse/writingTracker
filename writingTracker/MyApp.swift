import SwiftUI

@main struct MyApp: App {
    /// One controller for the whole app, shared by the menu bar label and the panel.
    @State private var controller = TimerController(store: SessionStore())

    var body: some Scene {
        // A menu bar item instead of a window. With LSUIElement set in the build
        // settings, the app has no Dock icon and lives only up here.
        MenuBarExtra {
            ContentView(controller: controller)
        } label: {
            Image(systemName: "pencil.line")
            if !controller.timer.isIdle {
                Text(clockText(controller.elapsed))
            }
        }
        .menuBarExtraStyle(.window)

        // The stats window, opened from the menu panel. It stays closed at launch.
        Window("Writing Stats", id: "stats") {
            DashboardView(store: controller.store)
        }
        .defaultSize(width: 520, height: 640)
        .defaultLaunchBehavior(.suppressed)
    }
}
