import AVFoundation
import CoreAudio
import Foundation

/// Monitors audio output device to detect headphone connection.
///
/// Used to only enable speech detection when headphones are connected,
/// preventing the microphone from picking up Mac's speaker audio.
@MainActor
@Observable
final class AudioOutputMonitor {

    // MARK: - Public State

    /// Whether headphones (or external audio device) are currently connected
    private(set) var isHeadphonesConnected: Bool = false

    // MARK: - Private State

    private var listenerHelper: AudioListenerHelper?

    // MARK: - Initialization

    init() {
        updateHeadphoneStatus()
        startMonitoring()
    }

    // MARK: - Public Methods

    /// Force refresh the headphone connection status
    func refresh() {
        updateHeadphoneStatus()
    }

    // MARK: - Private Methods

    private func updateHeadphoneStatus() {
        let deviceName = Self.getOutputDeviceName().lowercased()
        print("[AudioOutputMonitor] Current output device: \(deviceName)")

        // Check if output is headphones or external device (not built-in speakers)
        let isExternal = !deviceName.contains("macbook") &&
                         !deviceName.contains("built-in") &&
                         !deviceName.contains("internal")

        let isHeadphones = deviceName.contains("headphone") ||
                           deviceName.contains("airpod") ||
                           deviceName.contains("earpod") ||
                           deviceName.contains("beats") ||
                           deviceName.contains("sony") ||
                           deviceName.contains("bose") ||
                           deviceName.contains("jabra") ||
                           deviceName.contains("usb") ||
                           deviceName.contains("bluetooth") ||
                           isExternal

        isHeadphonesConnected = isHeadphones
        print("[AudioOutputMonitor] Headphones connected: \(isHeadphonesConnected)")
    }

    private static func getOutputDeviceName() -> String {
        var defaultDeviceID = AudioDeviceID()
        var propertySize = UInt32(MemoryLayout<AudioDeviceID>.size)

        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            &propertySize,
            &defaultDeviceID
        )

        guard status == noErr else {
            return "Unknown"
        }

        // Get device name
        propertyAddress.mSelector = kAudioDevicePropertyDeviceNameCFString
        propertyAddress.mScope = kAudioObjectPropertyScopeGlobal

        var deviceName: CFString = "" as CFString
        propertySize = UInt32(MemoryLayout<CFString>.size)

        let nameStatus = AudioObjectGetPropertyData(
            defaultDeviceID,
            &propertyAddress,
            0,
            nil,
            &propertySize,
            &deviceName
        )

        if nameStatus == noErr {
            return deviceName as String
        }

        return "Unknown"
    }

    private func startMonitoring() {
        listenerHelper = AudioListenerHelper { [weak self] in
            Task { @MainActor in
                self?.updateHeadphoneStatus()
            }
        }
    }
}

// MARK: - Audio Listener Helper

/// Non-actor-isolated helper for CoreAudio property listener.
/// CoreAudio callbacks run on system threads and cannot be in @MainActor context.
private final class AudioListenerHelper: @unchecked Sendable {
    private var listenerBlock: AudioObjectPropertyListenerBlock?

    init(onChange: @escaping @Sendable () -> Void) {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        listenerBlock = { _, _ in
            onChange()
        }

        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            nil,
            listenerBlock!
        )
    }

    deinit {
        guard let block = listenerBlock else { return }

        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        AudioObjectRemovePropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            nil,
            block
        )
    }
}
