# Phase 2: Volume Control - Research

**Researched:** 2026-02-05
**Domain:** macOS system volume control with smooth fading and automatic restoration
**Confidence:** HIGH

## Summary

This phase implements smooth volume ducking (lowering) when speech is detected and automatic restoration 3 seconds after speech stops. The core challenge is that ISSoundAdditions (our chosen library from project research) does NOT have built-in fade functionality - it only provides immediate volume get/set. We must implement our own Timer-based fading algorithm.

The standard approach for smooth volume fading uses a Timer that fires 30 times per second, adjusting volume incrementally. Exponential/logarithmic curves sound more natural than linear fades due to human hearing characteristics. The 3-second restore delay requires a debounce pattern using Swift concurrency's `Task.sleep()` with cancellation.

**Primary recommendation:** Build a `VolumeController` class that wraps ISSoundAdditions with: (1) a Timer-based exponential fade algorithm, (2) a cancellable Task for the 3-second restore delay, and (3) state tracking to preserve the user's original volume.

## Standard Stack

The established libraries/tools for this domain:

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| ISSoundAdditions | 2.0.1 | System volume get/set | Clean Swift API over CoreAudio. Simple: `Sound.output.volume = 0.3`. Already in project stack. |
| Foundation Timer | Built-in | Smooth fade animation | Standard approach for periodic volume adjustments. 30 updates/sec is smooth. |
| Swift Concurrency | Built-in | Restore delay debounce | `Task.sleep()` with cancellation for trailing-edge debounce pattern. |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| swift-async-algorithms | 1.0+ | Debounce AsyncSequence | Only if using AsyncSequence for speech events. Overkill for simple delay. |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| ISSoundAdditions | SimplyCoreAudio | More features (device enumeration) but heavier. Use if multi-device support needed. |
| Timer | CADisplayLink | More precise timing but overkill for 30 FPS updates. Timer is sufficient. |
| Task.sleep debounce | Combine debounce | Would require mixing paradigms. Stick with async/await since we're on macOS 14+. |

**Installation:**
Already in Package.swift from Phase 1:
```swift
.package(url: "https://github.com/InerziaSoft/ISSoundAdditions", from: "2.0.1")
```

## Architecture Patterns

### Recommended Project Structure
```
Sources/MuteBitch/
├── Audio/
│   ├── VolumeController.swift     # Fading, ducking, restore logic
│   └── SpeechDetector.swift       # (Phase 3) VAD integration
├── Models/
│   └── AppState.swift             # @Observable state
└── Views/
    └── ContentView.swift          # Test duck button
```

### Pattern 1: VolumeController as @Observable Class
**What:** Single class managing all volume state and transitions
**When to use:** When volume state needs to drive UI updates (current volume indicator, duck status)
**Example:**
```swift
// Source: Cephalopod fading algorithm + ISSoundAdditions API
import ISSoundAdditions

@Observable
final class VolumeController {
    // State
    private(set) var currentVolume: Float = 1.0
    private(set) var isDucked: Bool = false
    private var originalVolume: Float = 1.0

    // Fade configuration
    private let fadeUpdatesPerSecond: Double = 30
    private let fadeDuration: TimeInterval = 0.3  // 300ms fade
    private let restoreDelay: TimeInterval = 3.0   // 3 sec after speech stops

    // Internal
    private var fadeTimer: Timer?
    private var restoreTask: Task<Void, Never>?

    // Duck volume (called when speech detected)
    func duck(to targetVolume: Float) {
        // Cancel any pending restore
        restoreTask?.cancel()
        restoreTask = nil

        // Save original if not already ducked
        if !isDucked {
            originalVolume = Sound.output.volume
        }

        // Start fade down
        startFade(to: targetVolume)
        isDucked = true
    }

    // Schedule restore (called when speech stops)
    func scheduleRestore() {
        // Cancel existing restore task (debounce)
        restoreTask?.cancel()

        // Start new restore task with delay
        restoreTask = Task {
            do {
                try await Task.sleep(for: .seconds(restoreDelay))
                await MainActor.run {
                    startFade(to: originalVolume)
                    isDucked = false
                }
            } catch {
                // Task cancelled - speech resumed
            }
        }
    }
}
```

### Pattern 2: Exponential Fade Algorithm
**What:** Timer-based volume interpolation with exponential easing
**When to use:** Always - linear fades sound abrupt to human ears
**Example:**
```swift
// Source: Cephalopod fade algorithm adapted for ISSoundAdditions
private func startFade(to targetVolume: Float) {
    fadeTimer?.invalidate()

    let startVolume = Sound.output.volume
    let volumeDelta = targetVolume - startVolume

    guard abs(volumeDelta) > 0.001 else {
        // Already at target
        currentVolume = targetVolume
        return
    }

    var currentStep = 0
    let totalSteps = Int(fadeDuration * fadeUpdatesPerSecond)
    let interval = 1.0 / fadeUpdatesPerSecond

    fadeTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] timer in
        guard let self else {
            timer.invalidate()
            return
        }

        currentStep += 1
        let progress = Float(currentStep) / Float(totalSteps)

        // Exponential ease-out: fast start, slow finish
        let easedProgress = 1 - pow(1 - progress, 3)

        let newVolume = startVolume + (volumeDelta * easedProgress)
        Sound.output.volume = newVolume
        self.currentVolume = newVolume

        if currentStep >= totalSteps {
            timer.invalidate()
            Sound.output.volume = targetVolume  // Ensure exact final value
            self.currentVolume = targetVolume
        }
    }
}
```

### Pattern 3: Trailing-Edge Debounce for Restore
**What:** Only restore volume after 3 seconds of NO speech (not after first silence)
**When to use:** When speech detection has gaps/pauses between words
**Example:**
```swift
// Source: Swift by Sundell async task delay pattern
// Called repeatedly while speech is NOT detected
func onSpeechEnded() {
    // Cancel previous restore timer (this is the debounce)
    restoreTask?.cancel()

    // Start new 3-second timer
    restoreTask = Task {
        do {
            try await Task.sleep(for: .seconds(3.0))
            // Only reaches here if 3 full seconds elapsed without cancellation
            restore()
        } catch {
            // Cancelled because speech resumed - do nothing
        }
    }
}

// Called when speech detected
func onSpeechStarted() {
    // Cancel any pending restore
    restoreTask?.cancel()
    restoreTask = nil

    if !isDucked {
        duck(to: duckLevel)
    }
}
```

### Anti-Patterns to Avoid
- **Linear fading:** Sounds robotic and abrupt. Always use exponential/logarithmic curves.
- **Not cancelling restore on new speech:** Volume will bounce up then immediately back down.
- **Setting volume directly without fade:** User perceives as jarring. Always fade, even short (100-300ms).
- **Polling volume instead of tracking state:** ISSoundAdditions reads CoreAudio each call. Cache the value.
- **Not preserving original volume:** User loses their preferred volume level. Always save before first duck.

## Don't Hand-Roll

Problems that look simple but have existing solutions:

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| System volume access | Raw CoreAudio calls | ISSoundAdditions | CoreAudio is C API with complex error handling. ISSoundAdditions wraps it cleanly. |
| Easing curves | Custom math | Standard ease-out formula | `1 - pow(1 - t, 3)` is well-tested. Don't reinvent. |

**Key insight:** The fading algorithm itself is simple enough to implement (30 lines). Don't add a library like Cephalopod - it's for AVAudioPlayer, not system volume.

## Common Pitfalls

### Pitfall 1: Volume Not Restored After App Crash
**What goes wrong:** App crashes while volume is ducked; user stuck at low volume
**Why it happens:** No persistence of original volume or crash recovery
**How to avoid:** Store original volume in UserDefaults. On app launch, check if volume seems ducked (unusually low) and offer to restore.
**Warning signs:** Testing crashes during duck state; user complaints about stuck volume

### Pitfall 2: External Volume Changes Ignored
**What goes wrong:** User changes volume via keyboard while ducked; restore overwrites their change
**Why it happens:** Blindly restoring saved `originalVolume` without checking current state
**How to avoid:** On restore, check if current volume differs significantly from ducked level. If higher, user raised it - don't lower it back.
**Warning signs:** User manually raises volume, it gets lowered by app

### Pitfall 3: Fade Timer Not Invalidated
**What goes wrong:** Multiple fade timers running simultaneously; volume jumps erratically
**Why it happens:** Starting new fade without stopping previous one
**How to avoid:** Always call `fadeTimer?.invalidate()` before creating new timer
**Warning signs:** Console shows multiple timer callbacks; volume oscillates

### Pitfall 4: Task Cancellation Not Handled
**What goes wrong:** Restore happens even though speech resumed
**Why it happens:** Not checking `Task.isCancelled` or not catching cancellation error
**How to avoid:** Use try/catch around `Task.sleep()` - cancellation throws error
**Warning signs:** Volume restores then immediately ducks again

### Pitfall 5: External Audio Devices Don't Support Volume Control
**What goes wrong:** `Sound.output.volume = X` silently fails; no ducking occurs
**Why it happens:** Some audio devices (HDMI monitors, some DACs) don't expose volume control to macOS
**How to avoid:** Check if volume actually changed after setting. Show user warning if device doesn't support software volume.
**Warning signs:** Duck button does nothing with certain audio devices

### Pitfall 6: Race Conditions in Async Restore
**What goes wrong:** Restore and duck happen simultaneously; inconsistent state
**Why it happens:** Restore task completes at same moment new speech detected
**How to avoid:** All state changes on MainActor. Check `isDucked` state before restore action.
**Warning signs:** `isDucked` shows false but volume is still low

## Code Examples

Verified patterns from official sources:

### Reading Current System Volume
```swift
// Source: ISSoundAdditions README
import ISSoundAdditions

let currentVolume = Sound.output.volume  // Returns Float 0.0-1.0
```

### Setting System Volume
```swift
// Source: ISSoundAdditions README
Sound.output.volume = 0.3  // Sets to 30%

// With error handling (manual mode)
do {
    try Sound.output.setVolume(0.3)
} catch {
    print("Failed to set volume: \(error)")
}
```

### Check/Set Mute State
```swift
// Source: ISSoundAdditions README
let isMuted = Sound.output.isMuted
Sound.output.isMuted = true  // Mute
Sound.output.isMuted = false // Unmute
```

### Exponential Ease-Out Function
```swift
// Source: Cephalopod algorithm, standard easing formula
// t = progress from 0.0 to 1.0
func easeOutCubic(_ t: Float) -> Float {
    return 1 - pow(1 - t, 3)
}

// For volume fade-in (start slow, end fast)
func easeInCubic(_ t: Float) -> Float {
    return pow(t, 3)
}
```

### Cancellable Async Delay (Debounce)
```swift
// Source: Swift by Sundell - Delaying an async Swift Task
var restoreTask: Task<Void, Never>?

func scheduleRestore() {
    restoreTask?.cancel()
    restoreTask = Task {
        do {
            try await Task.sleep(for: .seconds(3.0))
            // Only executes if not cancelled
            restore()
        } catch {
            // CancellationError - task was cancelled
        }
    }
}

func cancelRestore() {
    restoreTask?.cancel()
    restoreTask = nil
}
```

### Complete Test Duck Button Action
```swift
// Example for Phase 2 success criteria: "Manual test duck button"
func testDuck() {
    let controller = VolumeController()

    // Duck to 30% with fade
    controller.duck(to: 0.3)

    // After 3 seconds, will auto-restore (simulating speech end)
    Task {
        try? await Task.sleep(for: .seconds(1))
        controller.scheduleRestore()  // This starts the 3-second countdown
    }
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Combine Timer.publish | Swift async/await | iOS 15 / macOS 12 | Simpler cancellation, no Combine boilerplate |
| Manual nanosecond math | `Task.sleep(for: .seconds(N))` | iOS 16 / macOS 13 | Duration type is cleaner than UInt64 nanoseconds |
| ObservableObject + @Published | @Observable macro | iOS 17 / macOS 14 | Simpler, automatic tracking |

**Deprecated/outdated:**
- `Task.sleep(nanoseconds:)`: Still works but `.seconds(N)` with Duration is preferred
- `NSSound.systemVolume`: Never existed. People confuse it with NSSound.volume (instance method, not system)
- `AVAudioSession.setCategory(.duckOthers)`: iOS only. macOS has no AVAudioSession.

## Open Questions

Things that couldn't be fully resolved:

1. **What if audio device doesn't support volume control?**
   - What we know: Some external devices (HDMI, certain DACs) don't expose volume to macOS
   - What's unclear: How ISSoundAdditions behaves - silent failure or error?
   - Recommendation: Test with `Sound.output.volume = X` then read back; if unchanged, warn user

2. **Should we limit maximum fade frequency?**
   - What we know: 30 updates/sec works well per Cephalopod. Timer fires on main thread.
   - What's unclear: Battery/CPU impact of sustained fading during long calls
   - Recommendation: Stick with 30 FPS. Fade duration is short (300ms) so impact minimal.

3. **User changes volume during duck - what to do?**
   - What we know: We can detect if volume changed externally
   - What's unclear: Best UX - restore to their new level? Original level? Ask?
   - Recommendation: On restore, check if current > duck_level. If so, user raised it - respect that.

## Sources

### Primary (HIGH confidence)
- [ISSoundAdditions GitHub](https://github.com/InerziaSoft/ISSoundAdditions) - API documentation, version 2.0.1
- [Swift by Sundell - Delaying async Task](https://www.swiftbysundell.com/articles/delaying-an-async-swift-task/) - Task.sleep pattern
- [Cephalopod GitHub](https://github.com/evgenyneu/Cephalopod) - Fading algorithm reference

### Secondary (MEDIUM confidence)
- [Apple swift-async-algorithms Debounce](https://github.com/apple/swift-async-algorithms/blob/main/Sources/AsyncAlgorithms/AsyncAlgorithms.docc/Guides/Debounce.md) - AsyncSequence debounce
- [Dr. Lex - Programming Volume Controls](https://www.dr-lex.be/info-stuff/volumecontrols.html) - Exponential fade theory
- [Gearspace - Exponential vs Logarithmic Fades](https://gearspace.com/board/music-computers/1343477-exponential-vs-logarithmic-fades.html) - Audio engineering best practices

### Tertiary (LOW confidence)
- WebSearch on macOS CoreAudio pitfalls - general patterns, needs validation

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - ISSoundAdditions verified, project already chose it
- Architecture: HIGH - Patterns verified from multiple sources (Cephalopod, Swift by Sundell)
- Pitfalls: MEDIUM - Based on general CoreAudio knowledge, some need testing validation

**Research date:** 2026-02-05
**Valid until:** 60 days (ISSoundAdditions is stable, Swift patterns stable)
