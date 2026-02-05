import AVFoundation
import Foundation

/// Permission status for microphone access.
enum MicrophonePermissionStatus: Sendable {
    case notDetermined
    case granted
    case denied
}

/// Error types for microphone operations.
enum MicrophoneError: Error, Sendable {
    case permissionDenied
    case engineStartFailed
}

/// Manages microphone permission and audio capture via AVAudioEngine.
///
/// Provides async permission requests and real-time audio sample streaming
/// for voice activity detection.
@MainActor
@Observable
final class MicrophoneManager {

    // MARK: - Public State

    /// Current microphone permission status
    private(set) var permissionStatus: MicrophonePermissionStatus = .notDetermined

    /// Whether audio capture is currently running
    private(set) var isCapturing: Bool = false

    // MARK: - Private State

    /// Audio capture helper runs outside MainActor to avoid concurrency issues with AVAudioEngine
    private var captureHelper: AudioCaptureHelper?

    // MARK: - Initialization

    init() {
        updatePermissionStatus()
    }

    // MARK: - Permission Handling

    /// Request microphone permission.
    /// Returns true if granted, false if denied.
    func requestPermission() async -> Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)

        switch status {
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .audio)
            permissionStatus = granted ? .granted : .denied
            return granted
        case .authorized:
            permissionStatus = .granted
            return true
        case .denied, .restricted:
            permissionStatus = .denied
            return false
        @unknown default:
            permissionStatus = .denied
            return false
        }
    }

    /// Update permission status from system.
    func updatePermissionStatus() {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        switch status {
        case .authorized:
            permissionStatus = .granted
        case .denied, .restricted:
            permissionStatus = .denied
        case .notDetermined:
            permissionStatus = .notDetermined
        @unknown default:
            permissionStatus = .notDetermined
        }
    }

    // MARK: - Audio Capture

    /// Start capturing audio from the microphone.
    ///
    /// - Parameter bufferCallback: Called with audio samples (Float array) for each buffer
    /// - Throws: MicrophoneError if permission denied or engine fails to start
    func start(bufferCallback: @escaping @Sendable ([Float]) async -> Void) async throws {
        guard permissionStatus == .granted else {
            throw MicrophoneError.permissionDenied
        }

        guard !isCapturing else { return }

        // Create helper outside of MainActor context
        captureHelper = AudioCaptureHelper()

        do {
            try captureHelper?.start(callback: bufferCallback)
            isCapturing = true
        } catch {
            captureHelper = nil
            throw MicrophoneError.engineStartFailed
        }
    }

    /// Stop audio capture and release resources.
    func stop() {
        captureHelper?.stop()
        captureHelper = nil
        isCapturing = false
    }
}

// MARK: - Audio Capture Helper

/// Non-actor-isolated helper for AVAudioEngine operations.
/// AVAudioEngine callbacks run on audio threads and cannot be in @MainActor context.
private final class AudioCaptureHelper: @unchecked Sendable {
    private var audioEngine: AVAudioEngine?
    private let lock = NSLock()

    func start(callback: @escaping @Sendable ([Float]) async -> Void) throws {
        lock.lock()
        defer { lock.unlock() }

        audioEngine = AVAudioEngine()
        guard let audioEngine else { return }

        let inputNode = audioEngine.inputNode

        // Note: Voice processing (setVoiceProcessingEnabled) provides echo cancellation
        // but also causes macOS to automatically duck other audio, which conflicts with
        // our volume control. Instead, we rely on headphone-only mode.

        let format = inputNode.outputFormat(forBus: 0)
        let bufferSize: AVAudioFrameCount = 4096

        inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: format) { buffer, _ in
            guard let channelData = buffer.floatChannelData else { return }
            let frameLength = Int(buffer.frameLength)
            let samples = Array(UnsafeBufferPointer(start: channelData[0], count: frameLength))

            Task.detached {
                await callback(samples)
            }
        }

        audioEngine.prepare()
        try audioEngine.start()
    }

    func stop() {
        lock.lock()
        defer { lock.unlock() }

        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
    }
}
