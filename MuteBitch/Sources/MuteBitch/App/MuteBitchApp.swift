import SwiftUI
import SettingsAccess

/// Main app entry point for Mute Bitch.
///
/// Configures the menu bar icon with dynamic state display and settings scene.
@main
struct MuteBitchApp: App {
    @State private var appState = AppState()
    @State private var volumeController = VolumeController()

    var body: some Scene {
        MenuBarExtra(
            "Mute Bitch",
            systemImage: appState.isEnabled ? "waveform.circle.fill" : "waveform.circle"
        ) {
            MenuBarContentView(appState: appState, volumeController: volumeController)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(appState: appState, volumeController: volumeController)
        }
    }
}
