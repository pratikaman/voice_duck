import SwiftUI
import AppKit

/// Settings panel content for configuring duck level and showing status.
///
/// Displays a slider for adjusting the volume level when speech is detected,
/// microphone permission status, and live detection status.
struct SettingsView: View {
    var coordinator: AppCoordinator

    private var appState: AppState { coordinator.appState }
    private var speechDetector: SpeechDetector { coordinator.speechDetector }
    private var volumeController: VolumeController { coordinator.volumeController }

    var body: some View {
        Form {
            Section("Volume Control") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Duck Level: \(Int(appState.duckLevel * 100))%")
                    Slider(value: Binding(
                        get: { appState.duckLevel },
                        set: { appState.duckLevel = $0 }
                    ), in: 0...1, step: 0.05)
                    Text("Volume will be reduced to this level when speech is detected")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            // Microphone section
            Section("Microphone") {
                HStack {
                    Text("Permission:")
                    Spacer()
                    Text(permissionStatusText)
                        .foregroundStyle(permissionStatusColor)
                }

                if speechDetector.permissionStatus == .denied {
                    Button("Open Privacy Settings") {
                        openMicrophonePrivacySettings()
                    }
                } else if speechDetector.permissionStatus == .notDetermined {
                    Button("Request Permission") {
                        Task {
                            _ = await speechDetector.requestPermission()
                        }
                    }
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
                        Text("Ducked - restoring in 4s...")
                            .foregroundStyle(.secondary)
                    }
                }

                Text("Click to test volume fade. Will restore after 4 seconds.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Status section
            Section("Status") {
                HStack {
                    Text("Detection:")
                    Spacer()
                    Text(speechDetector.isRunning ? "Running" : "Stopped")
                }
                HStack {
                    Text("Speech:")
                    Spacer()
                    Text(speechDetector.isSpeechDetected ? "Detected" : "None")
                        .foregroundStyle(speechDetector.isSpeechDetected ? .green : .secondary)
                }
                HStack {
                    Text("Volume:")
                    Spacer()
                    Text("\(Int(volumeController.currentVolume * 100))%")
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 350, height: 400)
    }

    private var permissionStatusText: String {
        switch speechDetector.permissionStatus {
        case .granted: return "Granted"
        case .denied: return "Denied"
        case .notDetermined: return "Not Requested"
        }
    }

    private var permissionStatusColor: Color {
        switch speechDetector.permissionStatus {
        case .granted: return .green
        case .denied: return .red
        case .notDetermined: return .secondary
        }
    }

    private func openMicrophonePrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }
}
