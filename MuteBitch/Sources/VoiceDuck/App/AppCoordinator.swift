import Foundation

/// Central coordinator that owns all app components and handles initialization.
///
/// This ensures speech detection starts at app launch, not when menu is first clicked.
@MainActor
@Observable
final class AppCoordinator {
    let appState = AppState()
    let volumeController = VolumeController()
    let speechDetector = SpeechDetector()
    let audioOutputMonitor = AudioOutputMonitor()

    private var isInitialized = false

    init() {
        // Wire up the callback immediately
        speechDetector.onSpeechStateChanged = { [weak self] isSpeechDetected in
            guard let self else { return }
            if isSpeechDetected {
                self.volumeController.cancelRestore()
                self.volumeController.duck(to: Float(self.appState.duckLevel))
            } else {
                self.volumeController.scheduleRestore()
            }
        }

        // Start detection after a brief delay to let everything initialize
        Task {
            await self.startDetectionIfNeeded()
        }
    }

    /// Whether detection should be active
    var shouldDetect: Bool {
        appState.isEnabled &&
        speechDetector.permissionStatus == .granted &&
        audioOutputMonitor.isHeadphonesConnected
    }

    /// Start detection if conditions are met
    func startDetectionIfNeeded() async {
        // Request permission if needed
        if speechDetector.permissionStatus == .notDetermined {
            _ = await speechDetector.requestPermission()
        }

        // Start or stop based on conditions
        await updateDetectionState()
    }

    /// Update detection state based on current conditions
    func updateDetectionState() async {
        if shouldDetect {
            try? await speechDetector.start()
        } else {
            speechDetector.stop()
        }
    }
}
