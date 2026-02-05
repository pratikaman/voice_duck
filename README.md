# VoiceDuck

A macOS menu bar app that automatically lowers your system volume when it detects someone talking to you.

## How It Works

VoiceDuck listens through your Mac's microphone and uses voice activity detection (VAD) to recognize speech. When someone starts talking, it "ducks" (lowers) your volume to a configurable level. When they stop, the volume smoothly restores.

Perfect for when you're wearing headphones and someone walks up to talk to you.

## Features

- **Automatic volume ducking** — Reduces volume when speech is detected
- **Configurable duck level** — Set how low the volume should drop (0-100%)
- **Headphone-only mode** — Only activates when headphones/AirPods are connected
- **Menu bar app** — Runs quietly in your menu bar, no dock icon
- **Privacy-focused** — All processing happens locally on your Mac

## Requirements

- macOS 14.0 (Sonoma) or later
- Microphone permission

## Installation

### From Source

```bash
cd VoiceDuck
swift build -c release
./scripts/create-app.sh
```

Then drag `VoiceDuck.app` to your Applications folder.

### Create DMG

```bash
./scripts/create-dmg.sh
```

## Usage

1. Launch VoiceDuck — it appears in your menu bar
2. Grant microphone permission when prompted
3. Connect headphones (required for detection to activate)
4. Adjust the duck level in Settings if needed

The menu bar icon shows:
- **Filled circle** — VoiceDuck is enabled and listening
- **Empty circle** — VoiceDuck is disabled or waiting for headphones

## Settings

Open Settings from the menu bar dropdown:

- **Duck Level** — How low to reduce volume when speech is detected (default: 20%)
- **Microphone Permission** — Status and quick access to Privacy settings
- **Test Duck** — Preview the volume ducking effect
- **Status** — Live detection status, speech indicator, and current volume

## Why Headphones Only?

VoiceDuck only activates when headphones are connected because:
- The microphone would pick up audio from your Mac's speakers
- This would cause false triggers and feedback loops
- Headphones isolate the playback audio from the microphone

## Dependencies

- [FluidAudio](https://github.com/FluidInference/FluidAudio) — Silero VAD for speech detection
- [ISSoundAdditions](https://github.com/InerziaSoft/ISSoundAdditions) — System volume control
- [SettingsAccess](https://github.com/orchetect/SettingsAccess) — SwiftUI settings window

## License

MIT
