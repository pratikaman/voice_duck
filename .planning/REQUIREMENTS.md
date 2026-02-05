# Requirements: Mute Bitch

**Defined:** 2025-02-05
**Core Value:** Hear people when they talk to you without removing headphones or manually adjusting volume

## v1 Requirements

Requirements for initial release. Each maps to roadmap phases.

### Menu Bar & UI

- [x] **UI-01**: App displays icon in macOS menu bar showing enabled/disabled state
- [x] **UI-02**: User can toggle detection on/off with one click from menu bar
- [x] **UI-03**: User can access settings panel from menu bar

### Volume Control

- [x] **VOL-01**: User can set duck level via slider (default ~20%)
- [x] **VOL-02**: Volume changes use smooth fade transitions
- [x] **VOL-03**: Volume restores automatically 3 seconds after speech stops

### Speech Detection

- [x] **DET-01**: App detects human speech via Mac microphone
- [x] **DET-02**: App requests microphone permission and handles denial gracefully

## v2 Requirements

Deferred to future release. Tracked but not in current roadmap.

### Enhanced Detection

- **DET-03**: App filters out user's own voice (don't trigger on self)
- **DET-04**: App filters out music vocals (don't trigger on songs)

### Polish & Reliability

- **UI-04**: Icon provides visual feedback when speech is detected
- **VOL-04**: App remembers volume state and recovers after crash
- **SYS-01**: App can launch at login
- **SYS-02**: App optimized for low CPU/battery impact
- **SYS-03**: App handles sleep/wake gracefully
- **SYS-04**: App handles audio device changes (headphones plugged/unplugged)

## Out of Scope

Explicitly excluded. Documented to prevent scope creep.

| Feature | Reason |
|---------|--------|
| Per-app volume control | System volume simpler, works universally |
| Voice commands | Detection only, no transcription needed |
| Recording/storage | Privacy — detection only, no capture |
| iOS/mobile version | macOS only for v1 |
| OAuth/accounts | Local app, no cloud features |

## Traceability

Which phases cover which requirements. Updated during roadmap creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| UI-01 | Phase 1 | Complete |
| UI-02 | Phase 1 | Complete |
| UI-03 | Phase 1 | Complete |
| VOL-01 | Phase 1 | Complete |
| VOL-02 | Phase 2 | Complete |
| VOL-03 | Phase 2 | Complete |
| DET-01 | Phase 3 | Complete |
| DET-02 | Phase 3 | Complete |

**Coverage:**
- v1 requirements: 8 total
- Mapped to phases: 8
- Unmapped: 0
- Complete: 8/8 ✓

---
*Requirements defined: 2025-02-05*
*Last updated: 2026-02-05 after Phase 3 completion*
