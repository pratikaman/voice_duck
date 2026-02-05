import SwiftUI
import SettingsAccess

/// Main app entry point for Mute Bitch.
///
/// Configures the menu bar icon with dynamic state display and settings scene.
/// Uses AppCoordinator to manage all components and ensure initialization at launch.
@main
struct MuteBitchApp: App {
    @State private var coordinator = AppCoordinator()

    var body: some Scene {
        MenuBarExtra(
            "Mute Bitch",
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
