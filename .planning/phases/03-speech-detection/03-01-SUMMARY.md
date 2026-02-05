---
phase: 03-speech-detection
plan: 01
subsystem: audio
tags: [fluidaudio, vad, silero, avaudioengine, microphone, speech-detection]

# Dependency graph
requires:
  - phase: 02-volume-control
    provides: VolumeController for ducking/restore when speech detected
provides:
  - FluidAudio package dependency for VAD
  - MicrophoneManager for permission handling and audio capture
  - SpeechDetector coordinator exposing isSpeechDetected state
affects: [03-02, ui-integration, settings-permissions]

# Tech tracking
tech-stack:
  added: [FluidAudio 0.12.0, swift-transformers, swift-jinja, swift-collections]
  patterns: [streaming VAD with state preservation, AVAudioEngine input tap, permission-first initialization]

key-files:
  created:
    - MuteBitch/Sources/MuteBitch/Audio/MicrophoneManager.swift
    - MuteBitch/Sources/MuteBitch/Audio/SpeechDetector.swift
  modified:
    - MuteBitch/Package.swift
    - MuteBitch/Sources/MuteBitch/Info.plist

key-decisions:
  - "Info.plist excluded from SwiftPM resources (limitation of SPM for plist files)"
  - "FluidAudio VAD threshold 0.5 as starting point (configurable later)"
  - "@MainActor isolation for audio controllers matching VolumeController pattern"

patterns-established:
  - "Permission-first: check/request permission before audio operations"
  - "Stream state preservation: maintain VadStreamState across audio chunks"
  - "Task dispatch from audio tap: avoid blocking audio thread"

# Metrics
duration: 4min
completed: 2026-02-05
---

# Phase 3 Plan 01: Speech Detection Foundation Summary

**FluidAudio Silero VAD integration with AVAudioEngine microphone capture for real-time speech detection**

## Performance

- **Duration:** 4 min
- **Started:** 2026-02-05T16:30:00Z
- **Completed:** 2026-02-05T16:36:00Z
- **Tasks:** 3
- **Files modified:** 4

## Accomplishments
- FluidAudio 0.12.0 dependency added with Silero VAD model support
- MicrophoneManager handles permission requests and AVAudioEngine audio capture
- SpeechDetector coordinates microphone and VAD, exposing isSpeechDetected state
- NSMicrophoneUsageDescription added for macOS microphone permission prompt

## Task Commits

Each task was committed atomically:

1. **Task 1: Add FluidAudio dependency and Info.plist** - `9414a93` (feat)
2. **Task 2: Create MicrophoneManager for permission and audio capture** - `bf599ac` (feat)
3. **Task 3: Create SpeechDetector coordinator with FluidAudio VAD** - `30ab93b` (feat)

## Files Created/Modified
- `MuteBitch/Package.swift` - Added FluidAudio dependency, excluded Info.plist from resources
- `MuteBitch/Sources/MuteBitch/Info.plist` - Added NSMicrophoneUsageDescription key
- `MuteBitch/Sources/MuteBitch/Audio/MicrophoneManager.swift` - Permission handling and AVAudioEngine capture
- `MuteBitch/Sources/MuteBitch/Audio/SpeechDetector.swift` - VAD coordinator with streaming state

## Decisions Made
- **Info.plist exclusion:** SwiftPM does not support Info.plist as a bundled resource. File exists for documentation and future Xcode project wrapper. Excluded via Package.swift to avoid build warning.
- **VAD threshold 0.5:** Default sensitivity per RESEARCH.md recommendation. Can be made configurable in settings later.
- **Stream state as instance property:** VadStreamState preserved across chunks for accurate detection continuity.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Info.plist cannot be bundled as SwiftPM resource**
- **Found during:** Task 1 (Add FluidAudio dependency and Info.plist)
- **Issue:** SwiftPM forbids Info.plist as top-level resource file
- **Fix:** Removed `resources: [.copy("Info.plist")]` and added `exclude: ["Info.plist"]` instead
- **Files modified:** MuteBitch/Package.swift
- **Verification:** Build succeeds without warning
- **Committed in:** 9414a93 (Task 1 commit)

---

**Total deviations:** 1 auto-fixed (blocking issue)
**Impact on plan:** Necessary fix for build to succeed. Info.plist still exists for documentation; proper bundling requires Xcode project wrapper (existing known concern in STATE.md).

## Issues Encountered
None - FluidAudio resolved and built successfully on first attempt.

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- SpeechDetector ready to be wired to VolumeController in Plan 02
- Permission UI can be added to SettingsView
- isSpeechDetected state observable for UI binding

---
*Phase: 03-speech-detection*
*Completed: 2026-02-05*
