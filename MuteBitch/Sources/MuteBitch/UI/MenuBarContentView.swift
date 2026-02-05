import SwiftUI
import SettingsAccess
import AppKit

/// The dropdown menu content for the menu bar icon.
///
/// Provides status indicator, toggle to enable/disable detection, settings access, and quit button.
/// Handles speech detection lifecycle and wires detection events to volume ducking.
struct MenuBarContentView: View {
    @Bindable var appState: AppState
    var volumeController: VolumeController
    var speechDetector: SpeechDetector
    @Environment(\.openSettingsLegacy) private var openSettingsLegacy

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
            Toggle("Detection Enabled", isOn: $appState.isEnabled)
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
        // Lifecycle management
        .task {
            // Request permission on first launch
            if speechDetector.permissionStatus == .notDetermined {
                _ = await speechDetector.requestPermission()
            }
            // Start detection if enabled and permission granted
            if appState.isEnabled && speechDetector.permissionStatus == .granted {
                try? await speechDetector.start()
            }
        }
        .onChange(of: appState.isEnabled) { _, isEnabled in
            Task {
                if isEnabled && speechDetector.permissionStatus == .granted {
                    try? await speechDetector.start()
                } else {
                    speechDetector.stop()
                }
            }
        }
        .onChange(of: speechDetector.isSpeechDetected) { _, isSpeechDetected in
            if isSpeechDetected {
                volumeController.cancelRestore()  // Cancel pending restore
                volumeController.duck(to: Float(appState.duckLevel))
            } else {
                volumeController.scheduleRestore()  // Debounced 3s restore
            }
        }
    }

    private var statusColor: Color {
        if speechDetector.permissionStatus == .denied {
            return .yellow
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
