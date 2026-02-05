import AVFoundation
import Foundation

/// Permission status for microphone access.
enum MicrophonePermissionStatus {
    case notDetermined
    case granted
    case denied
}

/// Error types for microphone operations.
enum MicrophoneError: Error {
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

    private var audioEngine: AVAudioEngine?
    private var audioBufferCallback: (([Float]) async -> Void)?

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
    func start(bufferCallback: @escaping ([Float]) async -> Void) async throws {
        guard permissionStatus == .granted else {
            throw MicrophoneError.permissionDenied
        }

        guard !isCapturing else { return }

        audioBufferCallback = bufferCallback
        audioEngine = AVAudioEngine()

        guard let audioEngine else { return }

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        // Buffer size for VAD - 4096 samples is good balance of latency/efficiency
        let bufferSize: AVAudioFrameCount = 4096

        inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: format) { [weak self] buffer, _ in
            guard let self else { return }

            // Convert AVAudioPCMBuffer to [Float]
            guard let channelData = buffer.floatChannelData else { return }
            let frameLength = Int(buffer.frameLength)
            let samples = Array(UnsafeBufferPointer(start: channelData[0], count: frameLength))

            // Process on main actor via Task
            Task { @MainActor in
                await self.audioBufferCallback?(samples)
            }
        }

        audioEngine.prepare()

        do {
            try audioEngine.start()
            isCapturing = true
        } catch {
            audioEngine.inputNode.removeTap(onBus: 0)
            self.audioEngine = nil
            throw MicrophoneError.engineStartFailed
        }
    }

    /// Stop audio capture and release resources.
    func stop() {
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        isCapturing = false
    }
}
