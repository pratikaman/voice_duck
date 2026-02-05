# Project Research Summary

**Project:** Mute Bitch - macOS Menu Bar Speech Detection App
**Domain:** Real-time audio processing with ambient awareness
**Researched:** 2026-02-05
**Confidence:** MEDIUM-HIGH

## Executive Summary

Mute Bitch is a macOS menu bar utility that automatically ducks system volume when it detects someone speaking to the user. Research reveals this is an underserved niche - Apple's AirPods Conversation Awareness triggers on the user's own voice (backwards for this use case), and general audio tools like SoundSource require manual configuration. The opportunity is in purpose-built ambient speech awareness for Mac users.

The recommended approach is a native Swift/SwiftUI app targeting macOS 13+ with a three-layer architecture: MenuBarExtra UI, AudioManager coordinator, and AVAudioEngine pipeline with Voice Activity Detection (VAD). The core technical stack is Swift 6 with FluidAudio for VAD, ISSoundAdditions for system volume control, and AVAudioEngine for microphone input. This combination provides on-device processing, low latency (sub-300ms), and minimal battery impact. The key is choosing VAD over full speech recognition - we need presence detection, not transcription.

Critical risks center on false positive management: distinguishing room speech from the user's own voice, rejecting music vocals, and calibrating energy thresholds across diverse environments. These require echo cancellation (AVAudioEngine voice processing mode), output correlation, and adaptive thresholds. The product lives or dies on detection accuracy - if it ducks when the user speaks or constantly triggers on background music, it's unusable. These challenges should drive phase ordering: establish reliable core detection before adding polish.

## Key Findings

### Recommended Stack

The stack prioritizes native macOS integration and on-device processing for privacy and performance. Key decision: target macOS 13+ to use SwiftUI MenuBarExtra (introduced in Ventura), which simplifies menu bar lifecycle management compared to legacy AppKit NSStatusBar.

**Core technologies:**
- **Swift 6.0+**: Modern concurrency (async/await), type safety, native to Apple platforms. Swift 6.1.2 available with Xcode 16.4.
- **SwiftUI with MenuBarExtra**: Native menu bar scene support (macOS 13+), declarative UI, Settings scene integration. Avoids AppKit complexity.
- **AVAudioEngine**: Apple's modern audio capture API, real-time microphone access via input node taps. No iOS-style AVAudioSession on macOS - direct engine control.
- **FluidAudio (0.7.9+)**: Pure Swift VAD with Silero integration, CoreML/ANE optimized, MIT licensed. Purpose-built for voice presence detection without full transcription overhead.
- **ISSoundAdditions (2.0.1)**: Clean Swift wrapper for CoreAudio volume control. Simple API: `Sound.output.volume = 0.3`. Only reliable way to control macOS system volume programmatically.
- **ServiceManagement (macOS 13+)**: SMAppService API for launch-at-login. Apple framework, replaces deprecated SMLoginItemSetEnabled.
- **SettingsAccess (2.1.0)**: Required for opening Settings from MenuBarExtra on macOS 14+ (legacy methods broken).

**Critical decision**: Use VAD (Voice Activity Detection), NOT speech recognition. FluidAudio provides "is someone talking?" answers in ~1ms per 30ms chunk. SFSpeechRecognizer would add 500ms+ latency, rate limits, privacy prompts, and is massive overkill for presence detection. This distinction is foundational.

**Deployment target**: macOS 13 Ventura minimum (for MenuBarExtra and SMAppService). Covers vast majority of active Macs while enabling modern SwiftUI patterns.

### Expected Features

Feature research reveals a clear MVP scope with strategic deferral of high-complexity items.

**Must have (table stakes):**
- Menu bar icon with status indicator (running/listening/paused states)
- Single-click toggle on/off (instant control without navigating menus)
- Basic VAD speech detection (Silero VAD via FluidAudio)
- System volume ducking when speech detected
- Configurable duck level (slider: 0-50%, default ~20%)
- Configurable silence delay (1-10 seconds before restoring, default 3s)
- Microphone permission request and graceful denial handling
- Launch at login option (standard utility app behavior)
- Visual feedback when actively detecting speech

**Should have (competitive advantage):**
- **Own-voice vs room-voice distinction**: Key differentiator from AirPods. Use AVAudioEngine voice processing with echo cancellation to filter user's own voice. This makes the product useful with speakers, not just headphones.
- **Smooth volume transitions**: Fade volume changes over 200-500ms (attack/release curves) instead of abrupt jumps. Critical for non-jarring UX.
- **Global keyboard shortcut**: Power user feature for quick toggle without clicking menu bar.
- **Adaptive sensitivity**: Auto-calibrate based on ambient noise floor. Prevents false positives in noisy environments and missed detections in quiet spaces.

**Defer (v2+):**
- **Music vocals filtering**: Technically complex ML problem (distinguishing singing from speech). May not be necessary if basic VAD is well-tuned with output correlation.
- **Per-app volume ducking**: Requires deep macOS audio routing integration. System-wide ducking is simpler and likely sufficient for MVP validation.
- **Speech-to-text transcription**: Completely different product. Privacy nightmare. Users can hear the speech themselves - transcription is scope creep.

**Anti-features to explicitly avoid:**
- Speech recognition for simple presence detection (use VAD instead)
- Always-on recording/logging (privacy concerns, storage bloat)
- Cloud-based processing (latency kills real-time use case)
- Automatic media pausing (jarring UX - ducking is smoother)

### Architecture Approach

A coordinator-based three-layer architecture isolates concerns and enables independent testing of the complex audio pipeline.

**Major components:**
1. **MenuBarExtra + AppState**: SwiftUI scene with @Observable state management. Single source of truth for UI (isEnabled, duckLevel, silenceDelay, isVoiceDetected). MenuBarExtra provides native menu bar integration.

2. **AudioManager (Coordinator)**: Orchestrates audio pipeline lifecycle. Owns AVAudioEngine, VoiceDetector, and VolumeDucker. Coordinates startup/shutdown, handles audio interruptions (sleep/wake, route changes), and manages state transitions. Prevents race conditions in real-time audio processing.

3. **Audio Processing Pipeline**: AVAudioEngine input node → buffer tap (1024 frames) → FluidAudio VAD → detection state → volume control action. Processes audio on high-priority thread, dispatches UI updates to main thread.

4. **VolumeController + VolumeDucker**: ISSoundAdditions wrapper for system volume get/set. VolumeDucker implements fade logic with timers (attack: ~200ms, release: ~500ms) and manages original volume persistence for crash recovery.

5. **Speech Distinguisher** (Phase 2): Filters own-voice and music vocals using echo cancellation, output correlation, and amplitude analysis. This is where competitive differentiation lives.

**Key architectural decisions:**
- **Callback-based audio processing**: Audio buffers arrive on high-priority threads. Can't use Swift async/await in audio callbacks - dispatch to main thread only for final state updates.
- **State-driven UI with @Observable**: macOS 14+ pattern, simpler than Combine. Automatic SwiftUI dependency tracking.
- **Coordinator pattern**: Single AudioManager coordinates complex lifecycle instead of scattered ownership. Simplifies reasoning about state.

**Recommended build order** (from ARCHITECTURE.md):
1. Phase 1: App shell → AppState → Settings UI → basic infrastructure
2. Phase 2: VolumeController → manual duck testing → prove volume control works before adding detection
3. Phase 3: Audio capture → permissions → prove mic access works
4. Phase 4: VAD integration → threshold tuning → connect detection to volume
5. Phase 5: Polish → speech distinguisher → smooth transitions → edge cases

### Critical Pitfalls

Research identified 10 major pitfalls. Top 5 by impact:

1. **Conflating VAD with Speech Recognition**: Developers reach for SFSpeechRecognizer when they only need presence detection. This adds massive complexity, privacy prompts, rate limits (1 min daily limit), 500ms+ latency, and is overkill. **Avoidance**: Use Voice Activity Detection (FluidAudio Silero VAD, or AVAudioEngine voice processing). VAD answers "is someone talking?" in ~1ms per chunk. Choose VAD from Phase 1 - this architectural decision is foundational and expensive to change later.

2. **Failing to Distinguish Own Voice from Room Speech**: Single microphone captures all audio. User's own voice (closest source) triggers detection most reliably, defeating the purpose entirely. User says "yes" and music ducks. **Avoidance**: Use AVAudioEngine voice processing with echo cancellation (removes user's own voice from input signal). Combine with amplitude threshold (room speech is quieter than near-field voice) and output correlation (if input correlates with output, it's speaker bleed). This is the key technical challenge and competitive differentiator. Address in Phase 2 with dedicated prototyping.

3. **Music Vocals Triggering Detection**: Songs with prominent vocals constantly trigger VAD. Energy-based detection can't distinguish singing from speech (both are human voice frequencies). **Avoidance**: Use echo cancellation to remove system audio output from microphone input. Add output correlation - if mic input matches system audio output, it's speaker bleed not room speech. Consider music vs speech classifier if basic correlation insufficient. Phase 2 challenge.

4. **Energy Threshold Miscalibration**: App works in quiet office but fails in noisy coffee shop (constant false positives) or quiet home (never triggers). Hardcoded thresholds don't handle variable noise floors. **Avoidance**: Auto-calibration on startup (sample ambient noise 2-3 seconds, set threshold relative to noise floor). Adaptive threshold with exponential moving average. User-adjustable sensitivity slider. Minimum SNR requirement (speech must be N dB above noise floor). Phase 2 core logic + Phase 4 calibration UI.

5. **Volume Restoration Race Conditions**: Volume gets stuck at ducked level after crash. User manually adjusts volume during ducking and app fights them. Rapid speech/silence causes erratic jumps. **Avoidance**: Store original volume in UserDefaults (survive crashes). Detect user volume changes during duck - adopt new level as "original" if user adjusts. Debounce restoration (wait 3s confirmed silence). Gradual fade transitions (200-500ms). Implement health check to self-correct if state drifts. Phase 3 critical implementation.

**Additional high-impact pitfalls:**
- NSStatusItem memory management: Must store as property or icon vanishes immediately (Swift ARC gotcha)
- SwiftUI menu bar memory leaks: Prefer MenuBarExtra (macOS 13+) over NSHostingView in NSMenuItem
- Microphone permission handling: Check authorization status before starting engine, handle denial gracefully
- Audio engine lifecycle: Handle sleep/wake, route changes, interruptions. Subscribe to notifications and restart engine.
- Latency vs accuracy: Target 100-200ms detection latency with 512-1024 sample buffers. Balance CPU efficiency with responsiveness.

## Implications for Roadmap

Based on research findings, recommended phase structure prioritizes proving core value proposition before adding complexity. The dependency chain is: infrastructure → volume control → audio capture → detection → distinguisher → polish.

### Phase 1: Foundation & Menu Bar Shell
**Rationale:** Establish project structure and prove menu bar integration works before tackling audio complexity. Get the app running and configurable first.

**Delivers:**
- Functional menu bar app with icon
- Settings UI for duck level and silence delay
- AppState management with user preferences persistence
- Launch at login integration (SMAppService)

**Addresses features:**
- Menu bar icon with status indicator (table stakes)
- Settings UI (table stakes)
- Launch at login option (table stakes)

**Avoids pitfalls:**
- NSStatusItem memory management (Pitfall #6) - store as property from start
- SwiftUI memory leaks (Pitfall #7) - use MenuBarExtra scene, not NSHostingView
- Choose MenuBarExtra over legacy AppKit patterns (macOS 13+ target)

**Tech from STACK.md:** Swift 6, SwiftUI MenuBarExtra, ServiceManagement, SettingsAccess

**Research needed:** None - standard patterns, well-documented

---

### Phase 2: Volume Control System
**Rationale:** Volume control is simpler than audio capture and has no permission complexity. Prove ducking works before adding detection. Manual trigger button enables testing transitions and timing without audio pipeline.

**Delivers:**
- System volume read/write via ISSoundAdditions
- Smooth fade implementation (attack/release curves)
- Manual duck/restore test button
- Original volume persistence (crash recovery)
- Volume restoration logic with debouncing

**Addresses features:**
- System volume ducking (table stakes)
- Smooth volume transitions (competitive advantage)
- Configurable duck level (table stakes)

**Avoids pitfalls:**
- Volume restoration race conditions (Pitfall #5) - implement crash recovery and user-override detection from start
- State management for volume - store original, handle user changes during duck
- Fade transitions to avoid jarring UX

**Tech from STACK.md:** ISSoundAdditions for CoreAudio wrapper

**Research needed:** None - ISSoundAdditions has clear API, volume control patterns well-documented

---

### Phase 3: Audio Capture & Permissions
**Rationale:** Audio capture has permission complexity. Isolate this before adding VAD. Prove microphone access works and displays visual confirmation (level meter) before processing for voice.

**Delivers:**
- Microphone permission request flow
- AVAudioEngine setup with input node tap
- Audio buffer capture (1024-frame buffers)
- Visual audio level indicator (debug/validation feature)
- Audio engine lifecycle management (sleep/wake, interruptions)

**Addresses features:**
- Microphone permission handling (table stakes)
- Audio input foundation for detection

**Avoids pitfalls:**
- Microphone permission handling (Pitfall #8) - check authorization before engine start, handle denial gracefully
- Audio engine lifecycle (Pitfall #9) - handle sleep/wake, route changes, interruptions from start
- Entitlements configuration (com.apple.security.device.audio-input)

**Tech from STACK.md:** AVAudioEngine, AVFoundation

**Research needed:** None - AVAudioEngine patterns well-documented, standard permission flow

---

### Phase 4: Voice Activity Detection
**Rationale:** Core value proposition. This is where product validation happens. Wire detection to volume control from Phase 2. Start with basic VAD before adding distinguisher complexity.

**Delivers:**
- FluidAudio VAD integration
- Basic speech presence detection
- Connect detection state to volume ducking
- Silence delay timer (configurable 1-10s)
- Detection threshold tuning
- Visual feedback when speech detected

**Addresses features:**
- Basic VAD speech detection (table stakes)
- Configurable silence delay (table stakes)
- Visual feedback when detecting (table stakes)
- Single-click toggle on/off (table stakes)

**Avoids pitfalls:**
- Choose VAD over speech recognition (Pitfall #1) - use FluidAudio, not SFSpeechRecognizer
- Latency tuning (Pitfall #10) - target <200ms detection latency with appropriate buffer sizes
- Callback-based processing - don't block audio thread

**Tech from STACK.md:** FluidAudio (Silero VAD)

**Research needed:** MINIMAL - FluidAudio documentation may be sparse, but Silero VAD is well-documented. Consider 1-2 hour spike on integration if docs insufficient.

**Validation question:** Does basic VAD provide value? Test in headphone scenario (no own-voice issue). If this doesn't work, rest is moot.

---

### Phase 5: Speech Distinguisher (Own Voice & Music Filtering)
**Rationale:** Key competitive differentiator. Requires working VAD from Phase 4 as foundation. This is the hardest technical challenge - research flagged it as HIGH complexity.

**Delivers:**
- AVAudioEngine voice processing mode with echo cancellation
- Own-voice filtering (removes user's voice from detection)
- Music vocal rejection via output correlation
- Near-field vs far-field amplitude analysis

**Addresses features:**
- Own-voice vs room-voice distinction (competitive advantage, HIGH complexity)
- Music vocals filtering (defer to v2, but may need basic version)

**Avoids pitfalls:**
- Own-voice triggering (Pitfall #2) - use echo cancellation, amplitude thresholds
- Music triggering (Pitfall #3) - output correlation, echo cancellation
- These are the #1 complaint from AirPods Conversation Awareness users

**Tech from STACK.md:** AVAudioEngine voice processing mode

**Research needed:** HIGH - This is niche signal processing territory. Recommend `/gsd:research-phase` before implementation. Need to research:
- AVAudioEngine voice processing configuration for echo cancellation
- Output correlation techniques for music rejection
- Amplitude-based near-field vs far-field discrimination
- Whether WebRTC APM (via RealTimeCutVADLibrary) provides better noise suppression

**Complexity flag:** This phase has highest risk of unexpected difficulty. Consider splitting into 5a (echo cancellation) and 5b (music filtering) if timeline pressure.

---

### Phase 6: Adaptive Calibration & Tuning
**Rationale:** Detection works but needs environment adaptation. Makes product robust across diverse use cases (quiet home office vs noisy coffee shop).

**Delivers:**
- Auto-calibration on startup (sample ambient noise floor)
- Adaptive threshold with exponential moving average
- User sensitivity slider (0-100, abstract away raw thresholds)
- Calibration UI with visual audio meter
- Manual re-calibration option

**Addresses features:**
- Adaptive sensitivity (competitive advantage)
- Configurable sensitivity for edge cases

**Avoids pitfalls:**
- Energy threshold miscalibration (Pitfall #4) - adaptive thresholds, user control
- "Works on my machine" syndrome from hardcoded values

**Research needed:** None - calibration patterns well-documented in speech recognition literature

---

### Phase 7: Polish & Edge Cases
**Rationale:** Refinements after core value proven. Launch blockers only.

**Delivers:**
- Global keyboard shortcut for toggle
- Multiple menu bar icon states (listening/paused/detecting)
- Error recovery for audio engine failures
- Edge case handling (device changes, no microphone, etc.)
- Performance profiling and optimization
- Memory leak testing (run for 8+ hours)

**Addresses features:**
- Global keyboard shortcut (competitive advantage)
- Menu bar icon state indicators (table stakes)

**Avoids pitfalls:**
- Audio engine lifecycle edge cases (Pitfall #9)
- Memory leaks (Pitfall #7) - test long-running sessions

**Research needed:** None - standard polish work

---

### Phase Ordering Rationale

1. **Dependencies drive order:** Can't test detection without audio capture. Can't test audio capture without permissions. Can't integrate detection with volume until volume control works independently.

2. **Isolate complexity:** Each phase tackles one hard problem. Phase 2 (volume) has no audio complexity. Phase 3 (audio) has no VAD complexity. Phase 4 (VAD) assumes volume and audio work. Phase 5 (distinguisher) is the only HIGH-risk phase - everything else should be working first.

3. **Enable early validation:** Phase 4 delivers testable core value (in headphone scenario). If basic VAD + ducking doesn't provide value, product is invalidated before investing in distinguisher complexity.

4. **Defer competitive advantages:** Own-voice filtering (Phase 5) is the key differentiator, but product must prove value with basic detection first. Distinguisher adds complexity - validate need before building.

5. **Avoid pitfalls proactively:** Pitfall mapping shows Phase 1 must address memory management, Phase 3 must handle permissions/lifecycle, Phase 5 must solve own-voice. Each phase explicitly addresses its mapped pitfalls.

### Research Flags

**Needs deeper research during planning:**
- **Phase 5 (Speech Distinguisher):** HIGH complexity, niche signal processing domain. Recommend `/gsd:research-phase` before starting to research:
  - AVAudioEngine voice processing mode configuration
  - Echo cancellation implementation patterns
  - Output correlation techniques
  - Near-field vs far-field acoustic discrimination
  - Whether to integrate WebRTC APM (via RealTimeCutVADLibrary alternative)

**Standard patterns (skip research-phase):**
- **Phase 1 (Foundation):** MenuBarExtra, AppState, Settings - standard SwiftUI patterns
- **Phase 2 (Volume Control):** ISSoundAdditions has clear API, volume control well-documented
- **Phase 3 (Audio Capture):** AVAudioEngine patterns extensively documented
- **Phase 4 (VAD Integration):** FluidAudio integration may need brief spike (1-2 hours) if docs sparse, but Silero VAD itself is well-documented
- **Phase 6 (Calibration):** Standard audio calibration patterns
- **Phase 7 (Polish):** Standard utility app patterns

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | All technologies verified via official docs and active GitHub repositories. Version numbers confirmed. FluidAudio (0.7.9), ISSoundAdditions (2.0.1), Swift 6.0+, macOS 13+ target all verified. No deprecated APIs. |
| Features | MEDIUM-HIGH | Table stakes features backed by AirPods Conversation Awareness comparison and menu bar app conventions. MVP scope clear. Own-voice filtering identified as key differentiator but HIGH complexity. Music filtering may be overestimated difficulty (echo cancellation may be sufficient). |
| Architecture | HIGH | Coordinator pattern, callback-based audio processing, state-driven UI are all standard patterns for real-time audio apps. Build order recommendations verified against dependency analysis. Phase structure tested in similar domains. |
| Pitfalls | MEDIUM-HIGH | Top 5 pitfalls verified via Apple forums, community sources, and WWDC sessions. Own-voice and music filtering identified as highest risk (Pitfalls #2-#3). Recovery strategies provided. Phase mapping shows when to address each pitfall. Some confidence tempered by lack of direct prior art for this exact use case. |

**Overall confidence:** MEDIUM-HIGH

Research is comprehensive for stack, architecture, and major pitfalls. Feature scope validated against existing products (AirPods, SoundSource). Primary uncertainty is in Phase 5 (speech distinguisher) - this is the most novel technical challenge with sparse documentation. Echo cancellation is well-documented, but combining it with output correlation and amplitude analysis for this specific use case is less proven.

### Gaps to Address

1. **Echo cancellation effectiveness:** Research confirms AVAudioEngine voice processing mode provides echo cancellation, but unclear how well it works for "remove user's own voice" vs "remove speaker output from mic input". May need experimentation in Phase 5 to find optimal configuration.

2. **Music vocal rejection sufficiency:** Uncertain whether echo cancellation alone is sufficient to reject music vocals, or whether additional music/speech classifier is needed. Research suggests output correlation should work, but may need validation. Consider starting Phase 5 with echo cancellation only, add music classifier only if insufficient.

3. **FluidAudio Swift 6 compatibility:** Stack research notes FluidAudio 0.7.9 is compatible with Swift 5.9+, but Swift 6 compatibility needs verification. May need to start with Swift 5.10 (Xcode 15.4) if compatibility issues arise. Low risk - most Swift 5.9 code works with Swift 6.

4. **Latency budget:** Research suggests <200ms detection latency is acceptable, but unclear if FluidAudio VAD can achieve this with 1024-sample buffers at 44.1kHz (~23ms buffer latency). May need tuning in Phase 4. If latency too high, consider reducing buffer size or using render callbacks instead of taps.

5. **Battery impact:** Research notes VAD is lightweight (~1ms per 30ms chunk), but actual battery impact of always-listening app not quantified. Should measure in Phase 4 and consider battery-aware modes (reduce VAD frequency on battery power).

**Handling strategy:**
- Gaps 1-2: Flag for Phase 5 research-phase. Dedicate research session before implementation.
- Gap 3: Verify during Phase 4 setup. Fallback to Xcode 15.4/Swift 5.10 if needed.
- Gaps 4-5: Measure during Phase 4 implementation. Iterate on configuration if needed.

## Sources

### Primary (HIGH confidence)
- **Apple Official Documentation:**
  - [AVAudioEngine Documentation](https://developer.apple.com/documentation/avfaudio/avaudioengine) - Audio capture architecture
  - [MenuBarExtra Documentation](https://developer.apple.com/documentation/swiftui/menubarextra) - SwiftUI menu bar scenes
  - [ServiceManagement Documentation](https://developer.apple.com/documentation/servicemanagement) - Launch at login APIs
  - [Sound Analysis Framework](https://developer.apple.com/documentation/soundanalysis) - Audio classification patterns

- **Verified GitHub Repositories:**
  - [FluidAudio](https://github.com/FluidInference/FluidAudio) - v0.7.9, MIT license, Silero VAD integration
  - [ISSoundAdditions](https://github.com/InerziaSoft/ISSoundAdditions) - v2.0.1, MIT license, CoreAudio wrapper
  - [SettingsAccess](https://github.com/orchetect/SettingsAccess) - v2.1.0, Settings scene access
  - [WhisperKit](https://github.com/argmaxinc/WhisperKit) - v0.9.0, MIT license (alternative VAD)
  - [RealTimeCutVADLibrary](https://github.com/helloooideeeeea/RealTimeCutVADLibrary) - v1.0.14 (ONNX + WebRTC APM)

- **Apple WWDC Sessions:**
  - [WWDC23: What's new in voice processing](https://developer.apple.com/videos/play/wwdc2023/10235/) - Voice processing mode, echo cancellation

### Secondary (MEDIUM confidence)
- [Apple Support - Adaptive Audio with AirPods](https://support.apple.com/en-us/104979) - Conversation Awareness behavior analysis
- [Picovoice VAD Guide](https://picovoice.ai/blog/complete-guide-voice-activity-detection-vad/) - VAD technology overview
- [Silero VAD GitHub](https://github.com/snakers4/silero-vad) - VAD model architecture
- [Rogue Amoeba SoundSource](https://rogueamoeba.com/soundsource/) - Competitor feature analysis
- [Apple Community - Conversation Awareness Issues](https://discussions.apple.com/thread/256095327) - User complaints and limitations
- [Medium - Building a macOS Menu Bar App](https://medium.com/@p_anhphong/what-i-learned-building-a-native-macos-menu-bar-app-eacbc16c2e14) - Architecture patterns
- [SimplyCoreAudio GitHub](https://github.com/rnine/SimplyCoreAudio) - Alternative volume control API

### Tertiary (LOW confidence)
- [ArXiv - Speech Activity Detection with Singing Voice](https://arxiv.org/html/2512.09713) - Speech vs singing technical challenge
- [Adaptive Digital - Far-field Mic Processing](https://www.adaptivedigital.com/g-pak/far-field-mic-processing/) - Near vs far-field detection
- [Codes of Interest - Energy Threshold Calibration](https://www.codesofinterest.com/2017/04/energy-threshold-calibration-in-speech-recognition.html) - Calibration patterns
- Various audio ducking tutorials (OBS, Logic Pro) - General ducking best practices
- Apple Developer Forums - AVAudioEngine troubleshooting threads

---
*Research completed: 2026-02-05*
*Ready for roadmap: yes*
