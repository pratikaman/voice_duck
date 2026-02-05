# Feature Research

**Domain:** macOS Ambient Sound Awareness / Speech Detection Menu Bar App
**Researched:** 2026-02-05
**Confidence:** MEDIUM (ecosystem has established patterns but few direct competitors)

## Feature Landscape

### Table Stakes (Users Expect These)

Features users assume exist. Missing these = product feels incomplete.

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| **Menu bar icon with status indicator** | Standard macOS utility pattern. Users need visual confirmation app is running and current state (listening/paused). | LOW | Use template images that adapt to light/dark mode. Show different states (active/disabled/detecting). |
| **Quick toggle on/off** | Users need instant control without navigating menus. AirPods Conversation Awareness has this. | LOW | Click menu bar icon to toggle. Consider global keyboard shortcut. |
| **Duck level slider** | Core value proposition. Users have different volume preferences during conversation. | LOW | Range 0-50% typically. Default ~20%. Store in UserDefaults. |
| **Silence delay configuration** | Users have different conversation patterns. Fixed 3-second delay won't work for everyone. | LOW | Range 1-10 seconds. Default 3 seconds. Shorter = more responsive, longer = less jarring during pauses. |
| **Basic settings UI** | Users expect to configure app behavior. No settings = "it just doesn't work for me" reviews. | MEDIUM | Simple preferences window. Duck level, silence delay, launch at login. |
| **Launch at login option** | Utility apps should start automatically. Manual launch defeats ambient awareness purpose. | LOW | Standard macOS pattern via SMAppService (modern) or LaunchServices. |
| **Microphone permission handling** | macOS requires explicit permission since Mojave. App must request and handle denial gracefully. | LOW | Use AVCaptureDevice authorization. Show clear explanation why mic access needed. |
| **Visual feedback when detecting speech** | Users need confirmation the app is working. "Is it even doing anything?" is common complaint. | LOW | Subtle icon change or menu bar animation. Don't be intrusive. |

### Differentiators (Competitive Advantage)

Features that set the product apart. Not required, but valuable.

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| **Own-voice vs room-voice distinction** | AirPods Conversation Awareness triggers on YOUR voice, not others talking TO you. Detecting external speech is the actual use case. | HIGH | Near-field vs far-field detection using acoustic pressure/velocity ratio. This is the key differentiator from AirPods. Requires signal processing expertise. |
| **Music vocals filtering** | Prevents false positives from music with vocals. Users playing music with singing shouldn't trigger ducking. | HIGH | Singing has higher pitch, different temporal patterns than speech. ML model or specialized DSP required. Research shows MFCCs + STFT features work but distinguishing singing from speech is a known hard problem. |
| **Per-app volume ducking** | Duck specific apps (Spotify, Music) rather than system-wide volume. More surgical control. | MEDIUM | Requires integration with macOS audio routing. SoundSource/Audio Hijack have solved this. Consider using their approach or audio tap APIs. |
| **Configurable global keyboard shortcut** | Power users want quick toggle without clicking. Works even when app is in background. | MEDIUM | Use KeyboardShortcuts library by sindresorhus. Store user preference in UserDefaults. CGEventTap for system-wide listening. |
| **Smooth volume transitions** | Abrupt volume changes are jarring. Gradual duck/restore improves UX. | LOW | Implement attack/release curves. ~200ms attack (duck), ~500ms release (restore). Makes transitions feel natural. |
| **Adaptive sensitivity** | Different environments have different noise floors. Office vs home vs coffee shop. | MEDIUM | Auto-calibrate threshold based on ambient noise. Or manual sensitivity slider. Prevents false positives in noisy environments. |
| **Multiple detection modes** | "Hearing aid" mode (amplify voices, don't duck) vs "Focus" mode (duck when speech detected). | MEDIUM | Same detection engine, different response. Expands use cases. |
| **Notification when speech detected** | For users who can't see menu bar (full-screen apps). Optional visual notification. | LOW | Use UserNotifications framework. Make it optional - most users won't want this. |

### Anti-Features (Commonly Requested, Often Problematic)

Features that seem good but create problems.

| Feature | Why Requested | Why Problematic | Alternative |
|---------|---------------|-----------------|-------------|
| **Speech-to-text transcription** | "Show me what they said!" | Massive scope creep. Privacy nightmare. Different use case entirely. Requires completely different tech (ASR vs VAD). | Focus on volume ducking. Users can hear the speech themselves. |
| **Always-on recording/logging** | "Let me see speech detection history" | Privacy concerns. Storage bloat. Users don't actually need this. Potential legal issues. | No logging. Ephemeral processing only. Clearly communicate in privacy policy. |
| **AI-powered speaker identification** | "Know who is talking to me" | Overkill for the use case. Training data needed. Privacy issues. Doesn't improve core value. | Simple presence detection is sufficient. |
| **Cloud-based speech processing** | "Better accuracy with server-side ML" | Latency kills the use case (needs real-time). Privacy concerns. Requires network. Unnecessary cost/complexity. | On-device processing only. Silero VAD and WebRTC VAD work well locally. |
| **Automatic response pausing (media control)** | "Pause Spotify when someone talks" | Jarring UX when playback stops/starts. Users lose their place. Ducking is smoother. | Duck volume, don't pause. Pausing should be manual if desired. |
| **Conversation transcription/notes** | "Take notes from conversations automatically" | Completely different product. Privacy concerns. Recording consent issues. | Out of scope. Recommend dedicated transcription apps. |
| **Wake word detection** | "Only duck when they say my name" | Adds complexity. Users don't always address by name. Misses the point - you want to hear ANY speech directed at you. | Detect any human speech. Name detection is different use case (Apple has this in Sound Recognition). |
| **Multi-microphone array support** | "Use multiple mics for better detection" | Most Macs have single mic. Complexity for edge case. | Optimize for built-in mic. Works for 95% of users. |

## Feature Dependencies

```
[Core Detection Engine]
    |
    +---> [Menu Bar UI] -----> [Settings UI]
    |           |
    |           +---> [Quick Toggle]
    |           |
    |           +---> [Visual Feedback]
    |
    +---> [Volume Control]
    |           |
    |           +---> [Smooth Transitions] (enhances)
    |           |
    |           +---> [Per-App Ducking] (extends, optional)
    |
    +---> [Microphone Permission]

[Own-Voice Filtering] --requires--> [Core Detection Engine]

[Music Vocals Filtering] --requires--> [Core Detection Engine]

[Global Keyboard Shortcut] --enhances--> [Quick Toggle]

[Adaptive Sensitivity] --enhances--> [Core Detection Engine]
```

### Dependency Notes

- **Core Detection Engine is foundational:** Everything depends on reliable VAD. Build and validate this first.
- **Menu Bar UI requires Detection Engine:** Can't show status without working detection.
- **Settings UI requires Menu Bar UI:** Settings accessed via menu bar popover/window.
- **Own-Voice Filtering is the key differentiator:** Build core detection first, then add this enhancement. This is what makes us better than AirPods Conversation Awareness.
- **Music Vocals Filtering is HIGH risk:** Complex ML problem. Consider deferring or scoping to "reduce false positives" rather than "eliminate."
- **Per-App Ducking conflicts with simple volume control:** Choose one approach. System-wide is simpler; per-app is more powerful but more complex.

## MVP Definition

### Launch With (v1)

Minimum viable product - what's needed to validate the concept.

- [x] **Menu bar icon with status** - Shows if app is running and actively listening
- [x] **Click to toggle** - Enable/disable detection with single click
- [x] **Basic VAD (voice activity detection)** - Detect human speech using Silero VAD or WebRTC VAD
- [x] **System volume ducking** - Lower macOS volume when speech detected
- [x] **Configurable duck level** - Slider in settings (0-50%)
- [x] **Configurable silence delay** - How long to wait before restoring volume (1-10s)
- [x] **Microphone permission flow** - Request and handle gracefully
- [x] **Launch at login option** - Standard utility app behavior

**Validation question:** Do users find value in automatic volume ducking when speech is detected?

### Add After Validation (v1.x)

Features to add once core is working.

- [ ] **Own-voice vs room-voice distinction** - Trigger: Users complain it triggers when THEY talk (cough, clear throat)
- [ ] **Smooth volume transitions** - Trigger: Users complain ducking feels "jarring" or "abrupt"
- [ ] **Global keyboard shortcut** - Trigger: Power users request faster toggle
- [ ] **Adaptive sensitivity** - Trigger: Users report too many false positives or missed detections
- [ ] **Menu bar icon variants** - Trigger: Users can't tell what state the app is in

### Future Consideration (v2+)

Features to defer until product-market fit is established.

- [ ] **Music vocals filtering** - Why defer: Technically complex, may not be necessary if basic VAD is tuned well
- [ ] **Per-app volume ducking** - Why defer: Requires deeper macOS audio integration, increases complexity
- [ ] **Multiple detection modes** - Why defer: Expands scope, validate core use case first
- [ ] **Audio input device selection** - Why defer: Most users have one mic, edge case

## Feature Prioritization Matrix

| Feature | User Value | Implementation Cost | Priority |
|---------|------------|---------------------|----------|
| Menu bar icon with status | HIGH | LOW | P1 |
| Click to toggle on/off | HIGH | LOW | P1 |
| Basic speech detection (VAD) | HIGH | MEDIUM | P1 |
| System volume ducking | HIGH | LOW | P1 |
| Duck level slider | HIGH | LOW | P1 |
| Silence delay config | MEDIUM | LOW | P1 |
| Microphone permission handling | HIGH | LOW | P1 |
| Launch at login | MEDIUM | LOW | P1 |
| Visual feedback when detecting | MEDIUM | LOW | P2 |
| Smooth volume transitions | MEDIUM | LOW | P2 |
| Own-voice filtering | HIGH | HIGH | P2 |
| Global keyboard shortcut | MEDIUM | MEDIUM | P2 |
| Adaptive sensitivity | MEDIUM | MEDIUM | P2 |
| Music vocals filtering | MEDIUM | HIGH | P3 |
| Per-app volume ducking | MEDIUM | HIGH | P3 |

**Priority key:**
- P1: Must have for launch (MVP)
- P2: Should have, add based on user feedback
- P3: Nice to have, future consideration

## Competitor Feature Analysis

| Feature | AirPods Conversation Awareness | SoundSource (Rogue Amoeba) | Mute Bitch (Our Approach) |
|---------|-------------------------------|---------------------------|---------------------------|
| **Trigger** | User's own voice starts speaking | Manual or sidechain audio | External speech (someone talking TO you) |
| **Detection method** | On-device ML on AirPods | Audio level threshold (sidechain) | VAD on Mac mic |
| **Volume control** | Lowers media, enhances voices | Ducks one source under another | Lowers system volume |
| **Requirements** | AirPods Pro 2+, iOS/macOS | Mac, $49 license | Mac, free/open-source |
| **False positive handling** | Known issues with coughs, throat clearing, singing | User-configured threshold | TBD - key challenge |
| **Restore behavior** | Automatic after conversation ends | Automatic when overlay source silent | After configurable silence delay |
| **Always listening** | Only when AirPods worn | No (user triggered) | Yes (when enabled) |
| **Privacy** | On-device only | On-device only | On-device only |

### Key Competitive Insights

1. **AirPods Conversation Awareness triggers on YOUR voice** - This is backwards for our use case. Users want to hear when OTHERS talk to them, not when they start talking.

2. **False positives are the #1 complaint** - AirPods users report coughs, throat clearing, singing, and humming triggering the feature. Our success depends on minimizing these.

3. **SoundSource requires manual setup** - It's a general audio tool, not purpose-built for this use case. We can win on simplicity and focus.

4. **No existing Mac app does exactly this** - The gap is: "detect external speech, automatically duck volume." This is the opportunity.

## Sources

### Primary Sources (HIGH confidence)
- [Apple Support - Adaptive Audio with AirPods](https://support.apple.com/en-us/104979) - Official Conversation Awareness documentation
- [Apple Support - Microphone Permission](https://support.apple.com/guide/mac-help/control-access-to-the-microphone-on-mac-mchla1b1e1fe/mac) - macOS privacy requirements
- [Picovoice VAD Guide](https://picovoice.ai/blog/complete-guide-voice-activity-detection-vad/) - VAD technology overview
- [Silero VAD GitHub](https://github.com/snakers4/silero-vad) - Open-source VAD implementation
- [Rogue Amoeba SoundSource](https://rogueamoeba.com/soundsource/) - Competitor analysis

### Secondary Sources (MEDIUM confidence)
- [ArXiv - Speech Activity Detection with Singing Voice](https://arxiv.org/html/2512.09713) - Technical challenge of speech vs singing
- [Adaptive Digital - Far-field Mic Processing](https://www.adaptivedigital.com/g-pak/far-field-mic-processing/) - Near-field vs far-field detection
- [Tom's Guide - Conversation Awareness](https://www.tomsguide.com/how-to/how-to-enable-airpods-conversation-awareness-iphone) - User experience analysis
- [Apple Community - Conversation Awareness Issues](https://discussions.apple.com/thread/256095327) - User complaints and limitations
- [KeyboardShortcuts by sindresorhus](https://github.com/sindresorhus/KeyboardShortcuts) - macOS keyboard shortcut implementation

### Tertiary Sources (LOW confidence - multiple WebSearch results)
- Various audio ducking tutorials (OBS, Logic Pro) - General ducking best practices
- macOS menu bar app development guides - UI patterns
- Voice activity detection comparisons - Technology selection

---
*Feature research for: Mute Bitch - macOS speech detection menu bar app*
*Researched: 2026-02-05*
