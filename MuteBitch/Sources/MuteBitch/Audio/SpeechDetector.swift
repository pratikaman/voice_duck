import FluidAudio
import Foundation

/// Coordinates microphone capture and voice activity detection.
///
/// Exposes `isSpeechDetected` state that changes when speech starts/stops.
/// Uses FluidAudio's Silero VAD for accurate speech detection.
@MainActor
@Observable
final class SpeechDetector {

    // MARK: - Public State

    /// Whether speech is currently detected
    private(set) var isSpeechDetected: Bool = false {
        didSet {
            if isSpeechDetected != oldValue {
                onSpeechStateChanged?(isSpeechDetected)
            }
        }
    }

    /// Callback fired when speech state changes (for direct wiring bypassing SwiftUI observation)
    var onSpeechStateChanged: (@MainActor (Bool) -> Void)?

    /// Whether detection is currently running
    private(set) var isRunning: Bool = false

    /// Microphone permission status (proxied from MicrophoneManager)
    var permissionStatus: MicrophonePermissionStatus {
        microphoneManager.permissionStatus
    }

    // MARK: - Private State

    private let microphoneManager = MicrophoneManager()
    private var vadManager: VadManager?
    private var streamState: VadStreamState?

    // MARK: - Configuration

    /// VAD sensitivity threshold (0.0-1.0). Higher = less sensitive.
    /// Set to 0.4 for good balance - detects quiet speech while avoiding noise triggers.
    /// Echo cancellation filters out speaker audio, so we can use a lower threshold.
    private let vadThreshold: Float = 0.4

    // MARK: - Public Methods

    /// Request microphone permission.
    /// Must be called before start().
    func requestPermission() async -> Bool {
        await microphoneManager.requestPermission()
    }

    /// Start speech detection.
    ///
    /// Initializes VAD (downloads model on first use if needed),
    /// starts microphone capture, and begins processing audio.
    ///
    /// - Throws: If permission denied or audio engine fails
    func start() async throws {
        guard !isRunning else { return }

        // Initialize VAD on first use
        if vadManager == nil {
            vadManager = try await VadManager(
                config: VadConfig(defaultThreshold: vadThreshold)
            )
        }

        // Create fresh stream state
        streamState = await vadManager?.makeStreamState()

        // Start microphone and process buffers
        try await microphoneManager.start { [weak self] samples in
            await self?.processAudioSamples(samples)
        }

        isRunning = true
    }

    /// Stop speech detection.
    func stop() {
        microphoneManager.stop()
        isRunning = false
        isSpeechDetected = false
    }

    // MARK: - Private Methods

    /// Process audio samples through VAD.
    private func processAudioSamples(_ samples: [Float]) async {
        guard let vadManager, let state = streamState else { return }

        do {
            let result = try await vadManager.processStreamingChunk(
                samples,
                state: state,
                config: .default,
                returnSeconds: true,
                timeResolution: 2
            )

            // Update state for next chunk (CRITICAL - streaming requires state continuity)
            streamState = result.state

            // Handle speech events
            if let event = result.event {
                switch event.kind {
                case .speechStart:
                    isSpeechDetected = true
                case .speechEnd:
                    isSpeechDetected = false
                }
            }
        } catch {
            // VAD errors shouldn't stop the entire detection
        }
    }
}
