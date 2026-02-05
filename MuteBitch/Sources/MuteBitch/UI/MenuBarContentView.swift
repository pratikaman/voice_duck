import SwiftUI
import SettingsAccess

/// The dropdown menu content for the menu bar icon.
///
/// Provides toggle to enable/disable detection, settings access, and quit button.
struct MenuBarContentView: View {
    @Bindable var appState: AppState
    var volumeController: VolumeController
    @Environment(\.openSettingsLegacy) private var openSettingsLegacy

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Detection Enabled", isOn: $appState.isEnabled)
                .toggleStyle(.switch)

            Divider()

            Button("Settings...") {
                try? openSettingsLegacy()
            }
            .keyboardShortcut(",", modifiers: .command)

            Divider()

            Button("Quit Mute Bitch") {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: .command)
        }
        .padding()
        .frame(width: 200)
        .openSettingsAccess()
    }
}
