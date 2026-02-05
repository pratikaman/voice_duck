import SwiftUI
import SettingsAccess

/// Main app entry point for VoiceDuck.
///
/// Configures the menu bar icon with dynamic state display and settings scene.
/// Uses AppCoordinator to manage all components and ensure initialization at launch.
@main
struct VoiceDuckApp: App {
    @State private var coordinator = AppCoordinator()

    var body: some Scene {
        MenuBarExtra(
            "VoiceDuck",
            systemImage: coordinator.appState.isEnabled ? "waveform.circle.fill" : "waveform.circle"
        ) {
            MenuBarContentView(coordinator: coordinator)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(coordinator: coordinator)
        }
    }
}
