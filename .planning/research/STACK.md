# Stack Research

**Domain:** macOS menu bar app with real-time speech detection
**Researched:** 2026-02-05
**Confidence:** HIGH (verified via official docs and GitHub repositories)

## Recommended Stack

### Core Technologies

| Technology | Version | Purpose | Why Recommended | Confidence |
|------------|---------|---------|-----------------|------------|
| Swift | 6.0+ | Primary language | Modern concurrency (async/await), type safety, Apple platform native. Swift 6.1.2 available with Xcode 16.4. | HIGH |
| SwiftUI | macOS 13+ | UI framework | MenuBarExtra scene native support, declarative UI, Settings scene integration. Introduced in macOS Ventura. | HIGH |
| AVAudioEngine | macOS 10.15+ | Audio input capture | Apple's modern audio API, real-time microphone access, tap-based buffer processing. No AVAudioSession on macOS - AVAudioEngine is the equivalent. | HIGH |
| CoreAudio | macOS 10.12+ | System volume control | Only reliable way to control macOS system volume programmatically. Required for volume ducking feature. | HIGH |

### Voice Activity Detection

| Library | Version | Purpose | Why Recommended | Confidence |
|---------|---------|---------|-----------------|------------|
| FluidAudio | 0.7.9+ | Voice Activity Detection | Pure Swift, Silero VAD integration, CoreML/ANE optimized, no GPL dependencies in core module. Fully local, low-latency. | HIGH |
| **Alternative:** RealTimeCutVADLibrary | 1.0.14 | VAD with noise suppression | ONNX Runtime based, includes WebRTC APM for noise suppression. Use if FluidAudio doesn't meet needs. | MEDIUM |
| **Alternative:** WhisperKit | 0.9.0+ | Full speech recognition + VAD | Overkill for just VAD - full transcription capability. Use only if speech content matters, not just presence. Requires macOS 14+. | MEDIUM |

**Recommendation: FluidAudio** - Purpose-built for VAD, lightweight, MIT licensed, optimized for Apple Neural Engine.

### System Volume Control

| Library | Version | Purpose | Why Recommended | Confidence |
|---------|---------|---------|-----------------|------------|
| ISSoundAdditions | 2.0.1 | System volume get/set | Clean Swift API over CoreAudio. Simple: `Sound.output.volume = 0.3`. Supports macOS 10.12+. | HIGH |
| **Alternative:** SimplyCoreAudio | 4.1.1 | Full audio device management | More comprehensive but heavier. Use if you need device enumeration, sample rate control, etc. | MEDIUM |

**Recommendation: ISSoundAdditions** - Focused API, does exactly what we need (get/set volume, mute/unmute).

### Supporting Libraries

| Library | Version | Purpose | When to Use | Confidence |
|---------|---------|---------|-------------|------------|
| SettingsAccess | 2.1.0 | Settings scene access | Required for opening Settings from MenuBarExtra. macOS 14 broke legacy methods. | HIGH |
| ServiceManagement | macOS 13+ | Launch at login | SMAppService API for login item registration. Apple framework, no external dependency. | HIGH |

### Development Tools

| Tool | Purpose | Notes |
|------|---------|-------|
| Xcode 16.4 | IDE and compiler | Required for Swift 6, macOS 15.3+ to run Xcode. Target can be lower. |
| Xcode 15.4 | Alternative IDE | Use if developing on macOS 14 Sonoma. Swift 5.10, can still target macOS 13+. |

## Minimum Deployment Target

**Recommended: macOS 13 Ventura**

| Component | Minimum macOS | Why |
|-----------|---------------|-----|
| MenuBarExtra (SwiftUI) | 13.0 | Scene type introduced in Ventura |
| SMAppService | 13.0 | Modern launch-at-login API |
| AVAudioEngine | 10.15 | Not a constraint |
| FluidAudio | ~13.0 | Inferred from ANE optimization |
| ISSoundAdditions | 10.12 | Not a constraint |

**Target macOS 13+ to use native SwiftUI MenuBarExtra.** Older targets require AppKit NSStatusBar approach.

## Installation

```swift
// Package.swift
dependencies: [
    // Voice Activity Detection
    .package(url: "https://github.com/FluidInference/FluidAudio.git", from: "0.7.9"),

    // System Volume Control
    .package(url: "https://github.com/InerziaSoft/ISSoundAdditions", from: "2.0.1"),

    // Settings Access (for menu bar apps)
    .package(url: "https://github.com/orchetect/SettingsAccess", from: "2.1.0"),
]
```

Or via Xcode: File > Add Package Dependencies

**Native frameworks (no package needed):**
- AVFoundation / AVFAudio (audio engine)
- ServiceManagement (launch at login)
- SwiftUI (UI)

## Alternatives Considered

| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|-------------------------|
| FluidAudio (VAD) | WhisperKit | Need actual speech transcription, not just detection |
| FluidAudio (VAD) | Apple SpeechDetector | iOS 26/macOS 26 only (not released yet, WWDC25 announced) |
| FluidAudio (VAD) | SoundAnalysis framework | Need to classify 300+ sound types, not just speech |
| ISSoundAdditions | SimplyCoreAudio | Need device enumeration, multiple output handling |
| ISSoundAdditions | Raw CoreAudio | Need maximum control, willing to write C/unsafe code |
| SwiftUI MenuBarExtra | AppKit NSStatusBar | Target macOS 12 or earlier |

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| SFSpeechRecognizer for VAD | Requires internet (unless on-device model), rate limited, overkill for presence detection | FluidAudio VAD |
| AVAudioSession | Does not exist on macOS - iOS only | AVAudioEngine directly |
| NSApp.sendAction for Settings | Removed in macOS 14 Sonoma | SettingsAccess library |
| SMLoginItemSetEnabled | Deprecated, replaced by SMAppService in macOS 13 | ServiceManagement SMAppService |
| Electron/web-based | Overkill, poor battery, not native feel | Native Swift/SwiftUI |
| PyAudio/Python | Cross-process complexity, not a menu bar citizen | Native Swift |

## Stack Patterns by Variant

**If targeting macOS 14+ only:**
- Can use WhisperKit (requires macOS 14)
- Can use native `openSettings()` environment action (Xcode 16)
- Simpler Settings handling

**If targeting macOS 13+ (recommended):**
- Use FluidAudio for VAD (broader compatibility)
- Use SettingsAccess for Settings scene opening
- Use SMAppService for launch-at-login

**If targeting macOS 12 or earlier:**
- Cannot use SwiftUI MenuBarExtra (requires AppKit NSStatusBar)
- Use SMLoginItemSetEnabled (deprecated but available)
- Significantly more complex - not recommended

## Architecture Implications

### Audio Pipeline

```
Microphone → AVAudioEngine (inputNode tap) → Audio Buffer → FluidAudio VAD → Speech Detected?
                                                                              ↓
                                                                    ISSoundAdditions (duck volume)
```

### Key Technical Decisions

1. **VAD over Transcription:** We need speech presence, not content. VAD is 10-100x lighter than full STT.

2. **No AVAudioSession:** macOS doesn't have it. Audio routing is automatic - system default input is used.

3. **CoreAudio for Volume:** Only official way to control system volume. No high-level Apple API exists.

4. **MenuBarExtra .window style:** Need sliders for duck level - menu style only supports text/buttons.

## Entitlements Required

```xml
<!-- Required for microphone access -->
<key>com.apple.security.device.audio-input</key>
<true/>

<!-- Info.plist - Required for permission dialog -->
<key>NSMicrophoneUsageDescription</key>
<string>Mute Bitch needs microphone access to detect when someone is talking to you.</string>

<!-- Optional: App Sandbox (recommended for distribution) -->
<key>com.apple.security.app-sandbox</key>
<true/>

<!-- Hide from Dock (menu bar only app) -->
<key>LSUIElement</key>
<true/>
```

## Version Compatibility

| Package | Compatible With | Notes |
|---------|-----------------|-------|
| FluidAudio 0.7.9 | Swift 5.9+, macOS 13+ | Verify against Swift 6 before adopting |
| ISSoundAdditions 2.0.1 | macOS 10.12+ | Very stable, CoreAudio-based |
| SettingsAccess 2.1.0 | Xcode 15+, macOS 11+ | Runtime support broad, build requires Xcode 15 |
| WhisperKit 0.9.0 | macOS 14+, Xcode 15+ | Apple Silicon only |

## Performance Considerations

| Concern | Approach |
|---------|----------|
| Battery drain | VAD is lightweight (~1ms per 30ms chunk). Avoid full transcription. |
| Memory | FluidAudio Silero model is ~1.8MB. Loads once, stays resident. |
| CPU | ANE offload where available. Minimal main thread impact. |
| Audio latency | AVAudioEngine tap with 1024-frame buffer = ~23ms at 44.1kHz. Acceptable. |

## Open Questions for Implementation

1. **Speech vs Own Voice:** FluidAudio VAD detects all speech. May need additional logic to distinguish "someone talking TO you" from "your own voice." Possible approaches:
   - Amplitude threshold (room speech is quieter than own voice close to mic)
   - Separate input devices (external mic aimed at room)
   - This is a UX/tuning problem, not a stack problem

2. **Music Vocals:** VAD may trigger on music with vocals. Mitigation:
   - User education (use instrumental music)
   - Sensitivity adjustment in settings
   - Advanced: train custom model to distinguish (out of scope for MVP)

## Sources

**Official Documentation:**
- [Apple AVAudioEngine Documentation](https://developer.apple.com/documentation/avfaudio/avaudioengine)
- [Apple MenuBarExtra Documentation](https://developer.apple.com/documentation/swiftui/menubarextra)
- [Apple ServiceManagement Documentation](https://developer.apple.com/documentation/servicemanagement)
- [Apple Sound Analysis Framework](https://developer.apple.com/documentation/soundanalysis)

**GitHub Repositories (verified):**
- [FluidAudio](https://github.com/FluidInference/FluidAudio) - v0.7.9, MIT license
- [ISSoundAdditions](https://github.com/InerziaSoft/ISSoundAdditions) - v2.0.1, MIT license
- [SettingsAccess](https://github.com/orchetect/SettingsAccess) - v2.1.0
- [WhisperKit](https://github.com/argmaxinc/WhisperKit) - v0.9.0, MIT license
- [RealTimeCutVADLibrary](https://github.com/helloooideeeeea/RealTimeCutVADLibrary) - v1.0.14

**Xcode/Swift Versions:**
- [Xcode Releases](https://xcodereleases.com/) - Xcode 16.4 (Swift 6.1.2), Xcode 15.4 (Swift 5.10)

---
*Stack research for: Mute Bitch - macOS menu bar speech detection app*
*Researched: 2026-02-05*
