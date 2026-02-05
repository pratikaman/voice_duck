import SwiftUI
import SettingsAccess

/// Main app entry point for Mute Bitch.
///
/// Configures the menu bar icon with dynamic state display and settings scene.
/// Instantiates core controllers (VolumeController, SpeechDetector) and wires them together.
@main
struct MuteBitchApp: App {
    @State private var appState = AppState()
    @State private var volumeController = VolumeController()
    @State private var speechDetector = SpeechDetector()

    var body: some Scene {
        MenuBarExtra(
            "Mute Bitch",
            systemImage: appState.isEnabled ? "waveform.circle.fill" : "waveform.circle"
        ) {
            MenuBarContentView(
                appState: appState,
                volumeController: volumeController,
                speechDetector: speechDetector
            )
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(
                appState: appState,
                volumeController: volumeController,
                speechDetector: speechDetector
            )
        }
    }
}
