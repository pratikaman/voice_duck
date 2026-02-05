# Architecture Research

**Domain:** macOS Menu Bar App with Real-Time Audio Processing
**Researched:** 2026-02-05
**Confidence:** MEDIUM-HIGH

## Standard Architecture

### System Overview

```
+-----------------------------------------------------------------------+
|                         Menu Bar Layer                                 |
|  +------------------+  +------------------+  +------------------+      |
|  |  MenuBarExtra    |  |  Status Item     |  |  Settings View   |      |
|  |  (SwiftUI Scene) |  |  (Icon/State)    |  |  (Preferences)   |      |
|  +--------+---------+  +--------+---------+  +--------+---------+      |
|           |                     |                     |                |
+-----------+---------------------+---------------------+----------------+
            |                     |                     |
            v                     v                     v
+-----------------------------------------------------------------------+
|                       Application Core                                 |
|  +------------------+  +------------------+  +------------------+      |
|  |  AppState        |  |  AudioManager    |  |  VolumeController|      |
|  |  (Observable)    |  |  (Coordinator)   |  |  (CoreAudio)     |      |
|  +--------+---------+  +--------+---------+  +--------+---------+      |
|           |                     |                     |                |
+-----------+---------------------+---------------------+----------------+
            |                     |                     |
            v                     v                     v
+-----------------------------------------------------------------------+
|                       Audio Processing Pipeline                        |
|  +------------------+  +------------------+  +------------------+      |
|  |  AVAudioEngine   |  |  VAD Processor   |  |  Speech Analyzer |      |
|  |  (Input Node)    |  |  (Silero/WebRTC) |  |  (Distinguisher) |      |
|  +--------+---------+  +--------+---------+  +--------+---------+      |
|           |                     |                     |                |
|           v                     v                     v                |
|  [Microphone] -----> [Audio Buffer] -----> [Voice Detected?]          |
|                                                   |                    |
|                           +--------- YES ---------+-------- NO        |
|                           v                                 v          |
|                    [Duck Volume]                     [Maintain/Restore]|
+-----------------------------------------------------------------------+
```

### Component Responsibilities

| Component | Responsibility | Typical Implementation |
|-----------|----------------|------------------------|
| MenuBarExtra | UI entry point, scene management | SwiftUI Scene with `.window` style |
| Status Item | Visual state indicator in menu bar | NSStatusItem with template image |
| Settings View | User preferences UI | SwiftUI View in popover or separate window |
| AppState | Centralized app state, user preferences | @Observable class (macOS 14+) |
| AudioManager | Orchestrates audio pipeline lifecycle | Singleton coordinating AVAudioEngine |
| VolumeController | System volume read/write operations | SimplyCoreAudio wrapper |
| AVAudioEngine | Audio capture and node graph | Input node with tap for buffer access |
| VAD Processor | Detects human voice presence | Silero VAD via ONNX or FluidAudio |
| Speech Analyzer | Distinguishes room speech vs self/music | Custom logic or SoundAnalysis framework |

## Recommended Project Structure

```
MuteBitch/
+-- App/
|   +-- MuteBitchApp.swift       # @main, MenuBarExtra scene
|   +-- AppDelegate.swift        # Optional: AppKit lifecycle hooks
|   +-- AppState.swift           # @Observable centralized state
|
+-- UI/
|   +-- MenuBarView.swift        # Menu bar popover content
|   +-- SettingsView.swift       # Preferences window
|   +-- StatusItemManager.swift  # NSStatusItem icon management
|
+-- Audio/
|   +-- AudioManager.swift       # Coordinates all audio components
|   +-- AudioInputCapture.swift  # AVAudioEngine setup, mic tap
|   +-- VoiceDetector.swift      # VAD integration (Silero/FluidAudio)
|   +-- SpeechDistinguisher.swift # Room voice vs self/music logic
|
+-- Volume/
|   +-- VolumeController.swift   # System volume control via CoreAudio
|   +-- VolumeDucker.swift       # Fade down/restore logic with timing
|
+-- Models/
|   +-- UserSettings.swift       # Duck level, delays, preferences
|   +-- DetectionState.swift     # Current detection status enum
|
+-- Utilities/
|   +-- Permissions.swift        # Microphone permission handling
|   +-- Constants.swift          # App-wide constants
```

### Structure Rationale

- **App/:** Entry point and global state. Keeps @main clean with state isolated.
- **UI/:** All user-facing views. Separates presentation from logic.
- **Audio/:** Audio processing pipeline. Most complex subsystem, isolated for testing.
- **Volume/:** System integration for volume control. Distinct from audio capture.
- **Models/:** Data structures. Plain Swift types, easily testable.
- **Utilities/:** Cross-cutting concerns like permissions.

## Architectural Patterns

### Pattern 1: Coordinator-Based Audio Pipeline

**What:** Single AudioManager coordinates AVAudioEngine, VAD, and volume control lifecycle.
**When to use:** Always for real-time audio apps. Prevents race conditions, manages resource lifecycle.
**Trade-offs:** Central point of control simplifies reasoning but creates a larger class.

**Example:**
```swift
@Observable
final class AudioManager {
    private var engine: AVAudioEngine?
    private var voiceDetector: VoiceDetector?
    private var volumeDucker: VolumeDucker?

    var isListening: Bool = false
    var isVoiceDetected: Bool = false

    func startListening() throws {
        guard !isListening else { return }

        engine = AVAudioEngine()
        let inputNode = engine!.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, time in
            self?.processAudioBuffer(buffer)
        }

        engine!.prepare()
        try engine!.start()
        isListening = true
    }

    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        // Feed buffer to VAD, update state
    }
}
```

### Pattern 2: State-Driven UI with @Observable

**What:** Single source of truth for app state drives all UI updates.
**When to use:** macOS 14+ apps. Simpler than Combine-based ObservableObject.
**Trade-offs:** Requires macOS 14+. Cleaner syntax, automatic dependency tracking.

**Example:**
```swift
@Observable
final class AppState {
    var isEnabled: Bool = true
    var duckLevel: Float = 0.3  // 0.0 to 1.0
    var silenceDelay: TimeInterval = 3.0
    var isVoiceDetected: Bool = false
    var currentVolume: Float = 1.0
}

// In SwiftUI View:
struct MenuBarView: View {
    @Bindable var state: AppState

    var body: some View {
        Toggle("Enabled", isOn: $state.isEnabled)
        Slider(value: $state.duckLevel, in: 0...1)
    }
}
```

### Pattern 3: Callback-Based Audio Processing

**What:** Audio buffer processing uses callbacks/delegates rather than async/await.
**When to use:** Real-time audio where latency matters. Audio callbacks run on high-priority threads.
**Trade-offs:** Can't use Swift concurrency in audio callbacks. Must dispatch to main thread for UI updates.

**Example:**
```swift
protocol VoiceDetectorDelegate: AnyObject {
    func voiceDetector(_ detector: VoiceDetector, didDetectVoice: Bool)
}

class VoiceDetector {
    weak var delegate: VoiceDetectorDelegate?

    func processBuffer(_ buffer: AVAudioPCMBuffer) {
        // VAD inference (must be fast, <10ms)
        let hasVoice = runVADInference(buffer)

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.delegate?.voiceDetector(self, didDetectVoice: hasVoice)
        }
    }
}
```

### Pattern 4: Smooth Volume Transitions

**What:** Volume changes use timed fades rather than abrupt jumps.
**When to use:** Always for user-facing volume control. Abrupt changes are jarring.
**Trade-offs:** Adds complexity, requires timer management. Worth it for UX.

**Example:**
```swift
class VolumeDucker {
    private var fadeTimer: Timer?
    private let volumeController: VolumeController
    private var targetVolume: Float = 1.0
    private var originalVolume: Float = 1.0

    func duckTo(level: Float, duration: TimeInterval = 0.3) {
        originalVolume = volumeController.currentVolume
        targetVolume = level
        startFade(to: level, duration: duration)
    }

    func restore(duration: TimeInterval = 0.5) {
        startFade(to: originalVolume, duration: duration)
    }

    private func startFade(to target: Float, duration: TimeInterval) {
        fadeTimer?.invalidate()
        let steps = 30
        let stepDuration = duration / Double(steps)
        let current = volumeController.currentVolume
        let delta = (target - current) / Float(steps)
        var step = 0

        fadeTimer = Timer.scheduledTimer(withTimeInterval: stepDuration, repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            step += 1
            self.volumeController.setVolume(current + delta * Float(step))
            if step >= steps {
                timer.invalidate()
            }
        }
    }
}
```

## Data Flow

### Primary Processing Flow

```
[Microphone Hardware]
        |
        v
[AVAudioEngine.inputNode] --- tap installed --->
        |
        v
[Audio Buffer (AVAudioPCMBuffer)]
        |
        +--- resample to 16kHz if needed --->
        |
        v
[Voice Activity Detector]
        |
        +--- speech probability score --->
        |
        v
[Detection Logic]
        |
        +--- threshold comparison + debouncing --->
        |
        v
[Voice Detected?] -- YES --> [Duck Volume] --> [Start Silence Timer]
        |
        NO
        |
        v
[Silence Timer Active?] -- YES, elapsed --> [Restore Volume]
        |
        NO
        v
[Continue Monitoring]
```

### State Management Flow

```
[AppState] <-- @Observable
     |
     +---> [MenuBarView] reads isEnabled, duckLevel
     |
     +---> [AudioManager] reads isEnabled, writes isVoiceDetected
     |
     +---> [VolumeDucker] reads duckLevel, silenceDelay
     |
     +---> [SettingsView] binds to duckLevel, silenceDelay
```

### Key Data Flows

1. **Audio Capture Flow:** Microphone -> AVAudioEngine -> Buffer -> VAD -> Detection State
2. **Volume Control Flow:** Detection State Change -> VolumeDucker -> SimplyCoreAudio -> System Volume
3. **User Settings Flow:** SettingsView -> AppState -> AudioManager/VolumeDucker configuration
4. **UI State Flow:** AppState.isVoiceDetected -> MenuBarView icon update

## Scaling Considerations

| Scale | Architecture Adjustments |
|-------|--------------------------|
| Single user (target) | Monolithic app, single process, in-memory state |
| Multiple audio devices | Add device selection UI, track per-device state |
| Complex detection | Add ML model manager, async model loading |

### Performance Priorities

1. **Audio buffer processing:** Must complete in <10ms to avoid audio glitches. Keep VAD inference lightweight.
2. **UI responsiveness:** Use MainActor for UI updates, don't block main thread with audio operations.
3. **Battery/CPU:** Consider reducing VAD frequency when laptop on battery, or using simpler VAD model.

## Anti-Patterns

### Anti-Pattern 1: Processing Audio on Main Thread

**What people do:** Run VAD inference directly in the main actor context.
**Why it's wrong:** Audio callbacks are high-priority. Dispatching to main thread adds latency. Heavy processing on main freezes UI.
**Do this instead:** Process audio on the audio thread, only dispatch result (bool) to main thread.

### Anti-Pattern 2: Polling Volume Instead of Observing

**What people do:** Use a timer to repeatedly check if volume changed.
**Why it's wrong:** Wastes CPU cycles, misses changes between polls, causes unnecessary work.
**Do this instead:** Use SimplyCoreAudio's notification system to observe `deviceVolumeDidChange`.

### Anti-Pattern 3: Tight Coupling Between Audio and UI

**What people do:** Have audio processing code directly update UI elements.
**Why it's wrong:** Makes testing hard, violates separation of concerns, can cause threading issues.
**Do this instead:** Audio components update AppState. UI observes AppState. No direct connection.

### Anti-Pattern 4: Ignoring Audio Session Interruptions

**What people do:** Assume AVAudioEngine will always work once started.
**Why it's wrong:** System events (calls, other apps) can interrupt audio. Engine can stop unexpectedly.
**Do this instead:** Handle `AVAudioEngine.configurationChangeNotification`, implement restart logic.

### Anti-Pattern 5: Hardcoded Sample Rates

**What people do:** Assume microphone always provides 44.1kHz or 48kHz audio.
**Why it's wrong:** Different mics have different native rates. VAD models expect specific rates (often 16kHz).
**Do this instead:** Query input node format, resample if necessary before VAD processing.

## Integration Points

### External Services

| Service | Integration Pattern | Notes |
|---------|---------------------|-------|
| System Microphone | AVAudioEngine.inputNode | Requires permission, handle denial gracefully |
| System Volume | SimplyCoreAudio / CoreAudio | Use default output device, observe changes |
| VAD Model | FluidAudio or RealTimeCutVADLibrary | Load model on startup, keep in memory |

### Internal Boundaries

| Boundary | Communication | Notes |
|----------|---------------|-------|
| UI <-> AppState | @Observable bindings | SwiftUI automatic updates |
| AppState <-> AudioManager | Direct property access | AudioManager writes detection state |
| AudioManager <-> VoiceDetector | Delegate callbacks | Decouple VAD implementation |
| AudioManager <-> VolumeDucker | Direct method calls | Triggered on state changes |
| VolumeDucker <-> VolumeController | Synchronous API calls | Volume changes are fast |

## Build Order Recommendations

Based on component dependencies, recommended implementation order:

### Phase 1: Foundation
1. **App shell with MenuBarExtra** - Establishes project structure, proves menu bar works
2. **AppState with UserSettings** - Central state before any features
3. **Basic SettingsView** - UI to configure duck level, enable/disable

**Rationale:** Get app running in menu bar first. State management foundation enables all other features.

### Phase 2: Volume Control
4. **VolumeController** - Read/write system volume via SimplyCoreAudio
5. **VolumeDucker** - Fade logic with timers
6. **Manual duck test** - Button in UI to trigger duck/restore

**Rationale:** Volume control is simpler than audio capture. Prove ducking works before adding detection.

### Phase 3: Audio Capture
7. **Permissions handling** - Microphone access request flow
8. **AudioInputCapture** - AVAudioEngine with input tap
9. **Audio level visualization** - Show captured audio works (debug feature)

**Rationale:** Audio capture has permission complexity. Isolate this before adding VAD.

### Phase 4: Voice Detection
10. **VoiceDetector** - Integrate Silero VAD or FluidAudio
11. **Detection threshold tuning** - Sensitivity settings
12. **Connect to VolumeDucker** - Wire detection to volume control

**Rationale:** VAD integration is the core differentiator. Requires audio capture working first.

### Phase 5: Polish
13. **Speech distinguisher** - Room voice vs self/music (if simple heuristic) or defer
14. **Status item icon states** - Visual feedback for detection state
15. **Silence timer logic** - 3-second delay before restore
16. **Edge case handling** - Interruptions, device changes, errors

**Rationale:** Refinements after core loop works.

## Sources

- [What I Learned Building a Native macOS Menu Bar App](https://medium.com/@p_anhphong/what-i-learned-building-a-native-macos-menu-bar-app-eacbc16c2e14) - Menu bar app architecture patterns (MEDIUM confidence - 403 on fetch but search snippet useful)
- [MenuBarExtra | Apple Developer Documentation](https://developer.apple.com/documentation/SwiftUI/MenuBarExtra) - SwiftUI scene for menu bar (HIGH confidence)
- [SimplyCoreAudio GitHub](https://github.com/rnine/SimplyCoreAudio) - Volume control API verified (HIGH confidence)
- [FluidAudio GitHub](https://github.com/FluidInference/FluidAudio) - VAD architecture verified (HIGH confidence)
- [RealTimeCutVADLibrary GitHub](https://github.com/helloooideeeeea/RealTimeCutVADLibrary) - VAD processing flow verified (HIGH confidence)
- [AVAudioEngine | Apple Developer Documentation](https://developer.apple.com/documentation/avfaudio/avaudioengine) - Audio engine architecture (HIGH confidence)
- [Sound Analysis | Apple Developer Documentation](https://developer.apple.com/documentation/soundanalysis) - Sound classification framework (HIGH confidence)
- [Audio Ducking Implementation](https://heyrahulrs.medium.com/how-to-lower-background-music-volume-when-playing-audio-in-swift-bb5ce9ef8f00) - Volume fade patterns (MEDIUM confidence)
- [Cephalopod GitHub](https://github.com/evgenyneu/Cephalopod) - Volume fade implementation (MEDIUM confidence)

---
*Architecture research for: macOS Menu Bar App with Real-Time Audio Processing*
*Researched: 2026-02-05*
