# Phase 3: Speech Detection - Research

**Researched:** 2026-02-05
**Domain:** Voice Activity Detection (VAD), macOS Microphone Access, Audio Capture
**Confidence:** HIGH

## Summary

This research investigates how to implement speech detection that triggers volume ducking on macOS. The primary challenge is detecting human speech from microphone input in real-time with low latency and minimal resource usage.

Three main approaches exist for Voice Activity Detection on macOS:
1. **FluidAudio** - Swift-native CoreML-based VAD using Silero models with Neural Engine optimization
2. **Apple's Native CoreAudio VAD** - Hardware-level VAD via `kAudioDevicePropertyVoiceActivityDetectionEnable`
3. **WebRTC VAD** - Traditional signal processing-based detection via CocoaPods libraries

The recommended approach is **FluidAudio** for several reasons: it's a pure Swift package compatible with SPM, supports macOS 14+ (matching project requirements), uses CoreML for efficient Neural Engine inference, provides a clean streaming API, and has been tested with Swift 6.

**Primary recommendation:** Use FluidAudio with its streaming VAD API to detect speech, feeding audio from AVAudioEngine input node taps, triggering VolumeController.duck() on speech start and VolumeController.scheduleRestore() on speech end.

## Standard Stack

The established libraries/tools for this domain:

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| FluidAudio | 0.12.0+ | Voice Activity Detection | CoreML-based Silero VAD, Swift-native, Neural Engine optimized, streaming API |
| AVAudioEngine | System | Audio capture from microphone | Apple's standard for real-time audio input/output |
| AVCaptureDevice | System | Microphone permission handling | Official API for media authorization on macOS |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| AudioConverter (FluidAudio) | 0.12.0+ | Resample to 16kHz mono | When mic format differs from VAD requirements |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| FluidAudio | Apple CoreAudio VAD | Native but requires C APIs, lower-level, less documentation |
| FluidAudio | WebRTC VoiceActivityDetector | Only available via CocoaPods, not SPM; older signal-processing approach |
| FluidAudio | Manual audio level thresholding | Misses quiet speech, triggers on non-speech sounds |

**Installation:**
```swift
// Package.swift
dependencies: [
    .package(url: "https://github.com/FluidInference/FluidAudio.git", from: "0.12.0"),
],
targets: [
    .executableTarget(
        name: "MuteBitch",
        dependencies: [
            "SettingsAccess",
            "ISSoundAdditions",
            .product(name: "FluidAudio", package: "FluidAudio")
        ],
        // ...
    )
]
```

**Info.plist Addition Required:**
```xml
<key>NSMicrophoneUsageDescription</key>
<string>MuteBitch needs microphone access to detect when you're speaking and automatically lower your Mac's volume.</string>
```

## Architecture Patterns

### Recommended Project Structure
```
Sources/MuteBitch/
├── App/
│   ├── MuteBitchApp.swift
│   └── AppState.swift          # Add: microphonePermission state
├── Audio/
│   ├── VolumeController.swift  # Existing
│   ├── SpeechDetector.swift    # NEW: Coordinates VAD + audio capture
│   └── MicrophoneManager.swift # NEW: AVAudioEngine + permission handling
├── UI/
│   ├── MenuBarContentView.swift # Add: permission status indicator
│   └── SettingsView.swift       # Add: permission button/info
└── Info.plist                   # Add: NSMicrophoneUsageDescription
```

### Pattern 1: SpeechDetector as Coordinator
**What:** A single @MainActor @Observable class that owns MicrophoneManager and VadManager, exposing `isSpeechDetected` state and coordinating the full pipeline.
**When to use:** When you need a clean API that integrates multiple subsystems.
**Example:**
```swift
// Source: Project pattern based on FluidAudio streaming API
@MainActor
@Observable
final class SpeechDetector {
    private(set) var isSpeechDetected: Bool = false
    private(set) var isRunning: Bool = false

    private var vadManager: VadManager?
    private var streamState: VadStreamState?
    private let microphoneManager = MicrophoneManager()

    func start() async throws {
        guard !isRunning else { return }

        // Initialize VAD on first use (downloads model if needed)
        if vadManager == nil {
            vadManager = try await VadManager(
                config: VadConfig(defaultThreshold: 0.5)
            )
        }
        streamState = await vadManager?.makeStreamState()

        // Start microphone, process buffers
        try await microphoneManager.start { [weak self] samples in
            await self?.processAudioSamples(samples)
        }
        isRunning = true
    }

    func stop() {
        microphoneManager.stop()
        isRunning = false
        isSpeechDetected = false
    }

    private func processAudioSamples(_ samples: [Float]) async {
        guard let vadManager, var state = streamState else { return }

        do {
            let result = try await vadManager.processStreamingChunk(
                samples,
                state: state,
                config: .default,
                returnSeconds: true,
                timeResolution: 2
            )
            streamState = result.state

            if let event = result.event {
                switch event.kind {
                case .speechStart:
                    isSpeechDetected = true
                case .speechEnd:
                    isSpeechDetected = false
                }
            }
        } catch {
            // Log error, continue processing
        }
    }
}
```

### Pattern 2: Permission-First Initialization
**What:** Request microphone permission before attempting any audio capture. Show clear UI state for denied permissions.
**When to use:** Always - macOS requires explicit permission and crashes without proper Info.plist entry.
**Example:**
```swift
// Source: Apple documentation pattern
import AVFoundation

enum MicrophonePermissionStatus {
    case notDetermined
    case granted
    case denied
}

@MainActor
@Observable
final class MicrophoneManager {
    private(set) var permissionStatus: MicrophonePermissionStatus = .notDetermined
    private var audioEngine: AVAudioEngine?
    private var audioBufferCallback: (([Float]) async -> Void)?

    init() {
        updatePermissionStatus()
    }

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

    private func updatePermissionStatus() {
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
}
```

### Pattern 3: AVAudioEngine Input Tap for Real-Time Audio
**What:** Install a tap on AVAudioEngine's inputNode to receive audio buffers without connecting to output.
**When to use:** When capturing microphone audio for analysis only (not playback).
**Example:**
```swift
// Source: Apple AVAudioEngine documentation pattern
func start(bufferCallback: @escaping ([Float]) async -> Void) async throws {
    guard permissionStatus == .granted else {
        throw MicrophoneError.permissionDenied
    }

    audioBufferCallback = bufferCallback
    audioEngine = AVAudioEngine()

    guard let audioEngine else { return }

    let inputNode = audioEngine.inputNode
    let format = inputNode.outputFormat(forBus: 0)

    // VAD expects 16kHz mono; capture at native rate and resample
    // FluidAudio's AudioConverter handles resampling internally
    let bufferSize: AVAudioFrameCount = 4096

    inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: format) { [weak self] buffer, time in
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
    try audioEngine.start()
}

func stop() {
    audioEngine?.inputNode.removeTap(onBus: 0)
    audioEngine?.stop()
    audioEngine = nil
}
```

### Anti-Patterns to Avoid
- **Starting audio capture before checking permission:** Will fail silently or crash
- **Using AVAudioEngine without preparing first:** Causes delayed start or failure
- **Processing audio on the tap callback thread:** Block audio processing; dispatch to Task
- **Hardcoding sample rates:** Microphone format varies by device; let FluidAudio resample
- **Not handling audio interruptions:** Phone calls, Siri can interrupt; add notification observers

## Don't Hand-Roll

Problems that look simple but have existing solutions:

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Voice detection | Audio level threshold checking | FluidAudio VAD | Level-based misses quiet speech, triggers on music/noise |
| Audio resampling | Manual sample rate conversion | FluidAudio AudioConverter | Proper interpolation is complex; edge cases abound |
| Streaming VAD state | Stateless per-chunk analysis | FluidAudio streaming API | Hysteresis and state management prevent flicker |
| Permission dialogs | Custom alert views | AVCaptureDevice.requestAccess | System dialogs are required and localized |

**Key insight:** Voice Activity Detection requires trained models to distinguish speech from noise. Simple amplitude thresholds will fail on quiet speech and trigger on non-speech sounds (typing, music, background noise). FluidAudio's Silero VAD is specifically trained to detect human voice patterns.

## Common Pitfalls

### Pitfall 1: Debug Builds Get Silent Microphone
**What goes wrong:** During development, microphone input returns all zeros with no error
**Why it happens:** Unsigned debug builds may not trigger permission prompt properly
**How to avoid:** Test with Release build signed with Developer ID, or enable Hardened Runtime in debug
**Warning signs:** Audio buffer frames are all 0.0, no permission dialog appears

### Pitfall 2: Missing Info.plist Entry Causes Crash
**What goes wrong:** App crashes on launch or when accessing microphone
**Why it happens:** macOS requires NSMicrophoneUsageDescription; missing = immediate termination
**How to avoid:** Add Info.plist key BEFORE any audio code runs
**Warning signs:** EXC_CRASH with privacy violation in crash log

### Pitfall 3: VAD Threshold Too Sensitive/Insensitive
**What goes wrong:** Triggers on breathing/background OR misses actual speech
**Why it happens:** Default threshold may not match environment
**How to avoid:** Make threshold configurable; start with 0.5, allow 0.3-0.8 range
**Warning signs:** Constant triggering, or speech goes undetected

### Pitfall 4: Audio Tap Callback Blocks Main Thread
**What goes wrong:** UI freezes, audio glitches
**Why it happens:** Heavy processing in tap callback runs on audio thread
**How to avoid:** Dispatch work to Task; keep tap callback minimal
**Warning signs:** Choppy audio, UI stutter

### Pitfall 5: Speech Detection Flickers On/Off
**What goes wrong:** Volume rapidly ducks and restores during continuous speech
**Why it happens:** Brief pauses in speech cause immediate "speech end" events
**How to avoid:** Use VolumeController.scheduleRestore() debouncing (already 3s); FluidAudio streaming has built-in hysteresis
**Warning signs:** Volume "pumping" during normal conversation

### Pitfall 6: AVAudioEngine Fails After System Sleep
**What goes wrong:** Audio capture stops working after Mac wakes from sleep
**Why it happens:** Audio device can disconnect/reconnect
**How to avoid:** Listen for AVAudioSession interruption notifications; restart engine
**Warning signs:** Works initially, fails after closing laptop lid

## Code Examples

Verified patterns from official sources:

### Check Microphone Permission Status
```swift
// Source: Apple AVCaptureDevice documentation
import AVFoundation

func checkMicrophonePermission() -> MicrophonePermissionStatus {
    switch AVCaptureDevice.authorizationStatus(for: .audio) {
    case .authorized:
        return .granted
    case .denied, .restricted:
        return .denied
    case .notDetermined:
        return .notDetermined
    @unknown default:
        return .notDetermined
    }
}
```

### Request Microphone Permission (Async)
```swift
// Source: Apple AVCaptureDevice documentation
func requestMicrophonePermission() async -> Bool {
    await AVCaptureDevice.requestAccess(for: .audio)
}
```

### Initialize FluidAudio VAD Manager
```swift
// Source: FluidAudio Documentation/VAD/GettingStarted.md
import FluidAudio

// Auto-downloads model on first use
let vadManager = try await VadManager(
    config: VadConfig(defaultThreshold: 0.5)
)
```

### Stream Audio Through VAD
```swift
// Source: FluidAudio Documentation/VAD/GettingStarted.md
var state = await vadManager.makeStreamState()

// For each chunk from microphone (any size works)
let result = try await vadManager.processStreamingChunk(
    audioSamples,      // [Float] from microphone
    state: state,
    config: .default,
    returnSeconds: true,
    timeResolution: 2
)

state = result.state  // MUST update state for next chunk

if let event = result.event {
    switch event.kind {
    case .speechStart:
        // Speech began - duck volume
        volumeController.duck(to: Float(appState.duckLevel))
    case .speechEnd:
        // Speech ended - schedule restore
        volumeController.scheduleRestore()
    }
}
```

### Integration with VolumeController
```swift
// Source: Project pattern matching Phase 2 VolumeController API
@MainActor
func handleSpeechEvent(_ event: VadStreamEvent,
                       volumeController: VolumeController,
                       duckLevel: Float) {
    switch event.kind {
    case .speechStart:
        volumeController.cancelRestore()  // Cancel any pending restore
        volumeController.duck(to: duckLevel)
    case .speechEnd:
        volumeController.scheduleRestore()  // Debounced 3s restore
    }
}
```

### Open System Preferences for Microphone
```swift
// Source: Apple documentation pattern for denied permissions
import AppKit

func openMicrophonePrivacySettings() {
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
        NSWorkspace.shared.open(url)
    }
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| WebRTC signal processing VAD | CoreML neural network VAD (Silero) | 2023-2024 | Much better accuracy on diverse speech |
| Polling audio levels | Event-driven streaming API | FluidAudio 0.7+ | Lower latency, cleaner code |
| CocoaPods for audio libraries | Swift Package Manager | Swift 5.3+ | Simpler dependency management |
| Timer-based async | Swift Concurrency (async/await) | Swift 5.5+ | Cleaner, safer concurrent code |

**Deprecated/outdated:**
- **VoiceActivityDetector (CocoaPods):** Still works but requires CocoaPods; no SPM support
- **Manual FFT-based speech detection:** Replaced by trained VAD models
- **Apple SFSpeechRecognizer for VAD:** Overkill; requires network for some features; higher latency

## Open Questions

Things that couldn't be fully resolved:

1. **FluidAudio Model Download Behavior**
   - What we know: Model auto-downloads on first use (~few MB)
   - What's unclear: Exact download size, offline-first bundling options
   - Recommendation: Test first-launch experience; consider showing download progress

2. **Apple Native VAD (kAudioDevicePropertyVoiceActivityDetectionEnable)**
   - What we know: Available via CoreAudio HAL APIs, hardware-level
   - What's unclear: Reliability across different Mac models, API stability
   - Recommendation: Stick with FluidAudio for cross-device consistency

3. **Intel Mac Performance**
   - What we know: FluidAudio supports Intel Macs, uses CPU fallback
   - What's unclear: Exact CPU usage on older Intel Macs
   - Recommendation: Test on Intel if supporting older hardware; threshold may need adjustment

## Sources

### Primary (HIGH confidence)
- [FluidAudio GitHub](https://github.com/FluidInference/FluidAudio) - VAD API, installation, streaming patterns
- [FluidAudio VAD Getting Started](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/VAD/GettingStarted.md) - Complete streaming API examples
- [FluidAudio API Documentation](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/API.md) - VadManager, VadConfig details
- [Apple WWDC23: What's new in voice processing](https://developer.apple.com/videos/play/wwdc2023/10235/) - Native macOS VAD APIs
- [Apple AVCaptureDevice Documentation](https://developer.apple.com/documentation/avfoundation/avcapturedevice) - Permission handling

### Secondary (MEDIUM confidence)
- [Apple Developer Forums - AVAudioEngine](https://developer.apple.com/forums/tags/avaudioengine) - Input tap patterns, common issues
- [Creating a Live Audio Waveform in SwiftUI](https://www.createwithswift.com/creating-a-live-audio-waveform-in-swiftui/) - Swift 6 + AVAudioEngine + @MainActor patterns

### Tertiary (LOW confidence)
- WebSearch results on microphone permission UX - General patterns, needs validation

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - FluidAudio well-documented, actively maintained, Swift 6 compatible
- Architecture: HIGH - Patterns match existing project structure and conventions
- Pitfalls: MEDIUM - Based on documentation and forums; some may need runtime validation

**Research date:** 2026-02-05
**Valid until:** ~2026-03-05 (30 days - FluidAudio is stable, APIs unlikely to change significantly)
