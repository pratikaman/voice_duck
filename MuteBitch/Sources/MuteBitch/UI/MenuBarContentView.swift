import SwiftUI
import SettingsAccess
import AppKit

/// The dropdown menu content for the menu bar icon.
///
/// Provides status indicator, toggle to enable/disable detection, settings access, and quit button.
struct MenuBarContentView: View {
    var coordinator: AppCoordinator
    @Environment(\.openSettingsLegacy) private var openSettingsLegacy

    private var appState: AppState { coordinator.appState }
    private var speechDetector: SpeechDetector { coordinator.speechDetector }
    private var volumeController: VolumeController { coordinator.volumeController }
    private var audioOutputMonitor: AudioOutputMonitor { coordinator.audioOutputMonitor }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Status section
            HStack {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(statusText)
                    .font(.headline)
            }

            Divider()

            // Enable/disable toggle
            Toggle("Detection Enabled", isOn: Binding(
                get: { appState.isEnabled },
                set: { newValue in
                    appState.isEnabled = newValue
                    Task {
                        await coordinator.updateDetectionState()
                    }
                }
            ))
            .toggleStyle(.switch)
            .disabled(speechDetector.permissionStatus == .denied)

            // Permission warning if denied
            if speechDetector.permissionStatus == .denied {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                    Text("Microphone access denied")
                        .font(.caption)
                }
                Button("Open Privacy Settings") {
                    openMicrophonePrivacySettings()
                }
                .font(.caption)
            }

            // Headphone status
            if appState.isEnabled && !audioOutputMonitor.isHeadphonesConnected {
                HStack {
                    Image(systemName: "headphones")
                        .foregroundStyle(.orange)
                    Text("Connect headphones to enable")
                        .font(.caption)
                }
            }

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
        .onChange(of: audioOutputMonitor.isHeadphonesConnected) { _, _ in
            Task {
                await coordinator.updateDetectionState()
            }
        }
    }

    private var statusColor: Color {
        if speechDetector.permissionStatus == .denied {
            return .yellow
        } else if appState.isEnabled && !audioOutputMonitor.isHeadphonesConnected {
            return .orange
        } else if speechDetector.isSpeechDetected {
            return .green
        } else if appState.isEnabled && speechDetector.isRunning {
            return .blue
        } else {
            return .gray
        }
    }

    private var statusText: String {
        if speechDetector.permissionStatus == .denied {
            return "Permission Denied"
        } else if appState.isEnabled && !audioOutputMonitor.isHeadphonesConnected {
            return "Waiting for Headphones"
        } else if speechDetector.isSpeechDetected {
            return "Speech Detected"
        } else if volumeController.isDucked {
            return "Restoring..."
        } else if appState.isEnabled && speechDetector.isRunning {
            return "Listening"
        } else {
            return "Disabled"
        }
    }

    private func openMicrophonePrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }
}
