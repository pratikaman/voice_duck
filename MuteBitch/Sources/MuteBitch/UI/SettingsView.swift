import SwiftUI

/// Settings panel content for configuring duck level.
///
/// Displays a slider for adjusting the volume level when speech is detected.
/// The duck level is bound to AppState and persists via UserDefaults.
struct SettingsView: View {
    @Bindable var appState: AppState
    var volumeController: VolumeController

    var body: some View {
        Form {
            Section("Volume Control") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Duck Level: \(Int(appState.duckLevel * 100))%")
                    Slider(value: $appState.duckLevel, in: 0...1, step: 0.05)
                    Text("Volume will be reduced to this level when speech is detected")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Test") {
                HStack {
                    Button("Test Duck") {
                        // Duck to appState.duckLevel, then schedule restore
                        volumeController.duck(to: Float(appState.duckLevel))
                        volumeController.scheduleRestore()
                    }
                    .disabled(volumeController.isDucked)

                    if volumeController.isDucked {
                        Text("Ducked - restoring in 3s...")
                            .foregroundStyle(.secondary)
                    }
                }

                Text("Click to test volume fade. Will restore after 3 seconds.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 350, height: 220)
    }
}
