# Phase 1: App Shell & Settings - Research

**Researched:** 2026-02-05
**Domain:** SwiftUI MenuBarExtra, Settings Scenes, User Preferences
**Confidence:** HIGH

## Summary

Phase 1 establishes the foundational menu bar application shell with toggle functionality and settings panel. The standard approach uses SwiftUI's `MenuBarExtra` scene with `.window` style for the settings interface, SF Symbols for status icons, and `@AppStorage` for persisting user preferences.

The key decisions are already locked from CONTEXT.md: SF Symbol-based icons with two states (enabled/disabled), toggle in menu dropdown, SwiftUI Settings scene via MenuBarExtra `.window` style, and duck level slider with 0-100% range at 5% increments defaulting to 20%. These align with modern macOS development patterns for menu bar utilities.

**Primary recommendation:** Use SwiftUI MenuBarExtra with `.window` style, @Observable for state management (macOS 14+), and @AppStorage for persisting the duck level preference.

## Standard Stack

The established libraries/tools for this domain:

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| SwiftUI | macOS 13+ | UI framework | Native MenuBarExtra scene, declarative UI, Settings integration |
| Swift | 6.0+ | Language | Modern concurrency, @Observable macro support |
| UserDefaults / @AppStorage | Native | Preference storage | Built-in SwiftUI integration, automatic UI updates |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| SettingsAccess | 2.1.0 | Settings scene access | Opening Settings from MenuBarExtra (macOS 14 broke legacy methods) |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| MenuBarExtra | NSStatusItem (AppKit) | More control but requires AppDelegate, more boilerplate |
| @Observable | ObservableObject + @Published | Works on macOS 13, but more verbose |
| @AppStorage | Manual UserDefaults | More control but no automatic UI binding |

**Installation:**
```swift
// Package.swift or Xcode Package Dependencies
dependencies: [
    .package(url: "https://github.com/orchetect/SettingsAccess", from: "2.1.0"),
]
```

**Native frameworks (no package needed):**
- SwiftUI (MenuBarExtra, Settings scene)
- Foundation (UserDefaults)

## Architecture Patterns

### Recommended Project Structure
```
MuteBitch/
├── App/
│   ├── MuteBitchApp.swift       # @main, MenuBarExtra scene + Settings scene
│   └── AppState.swift           # @Observable centralized state
├── UI/
│   ├── MenuBarContentView.swift # Menu dropdown content (toggle, settings link)
│   └── SettingsView.swift       # Duck level slider, preferences
├── Models/
│   └── UserSettings.swift       # Duck level, enabled state (optional - can use AppState)
└── Info.plist                   # LSUIElement = true
```

### Pattern 1: MenuBarExtra with Dynamic Icon
**What:** Use string interpolation or conditional logic to change the menu bar icon based on app state.
**When to use:** Always - users need visual feedback of enabled/disabled state.
**Example:**
```swift
// Source: Apple Developer Forums + community patterns
@main
struct MuteBitchApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        MenuBarExtra(
            "Mute Bitch",
            systemImage: appState.isEnabled ? "waveform.circle.fill" : "waveform.circle"
        ) {
            MenuBarContentView(appState: appState)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(appState: appState)
        }
    }
}
```

### Pattern 2: @Observable State Management (macOS 14+)
**What:** Single source of truth for app state using Swift's @Observable macro.
**When to use:** macOS 14+ apps. Simpler than Combine-based ObservableObject.
**Example:**
```swift
// Source: Swift 5.9+ / macOS 14+ Observation framework
@Observable
final class AppState {
    var isEnabled: Bool = true {
        didSet { UserDefaults.standard.set(isEnabled, forKey: "isEnabled") }
    }
    var duckLevel: Double = 0.20 {
        didSet { UserDefaults.standard.set(duckLevel, forKey: "duckLevel") }
    }

    init() {
        self.isEnabled = UserDefaults.standard.object(forKey: "isEnabled") as? Bool ?? true
        self.duckLevel = UserDefaults.standard.object(forKey: "duckLevel") as? Double ?? 0.20
    }
}
```

### Pattern 3: @AppStorage for Simple Preferences
**What:** Property wrapper that binds directly to UserDefaults with automatic UI updates.
**When to use:** Simple preferences that only need reading/writing without complex logic.
**Example:**
```swift
// Source: Apple Documentation - @AppStorage
struct SettingsView: View {
    @AppStorage("duckLevel") private var duckLevel: Double = 0.20
    @AppStorage("isEnabled") private var isEnabled: Bool = true

    var body: some View {
        Form {
            Toggle("Detection Enabled", isOn: $isEnabled)
            Slider(value: $duckLevel, in: 0...1, step: 0.05) {
                Text("Duck Level: \(Int(duckLevel * 100))%")
            }
        }
    }
}
```

### Pattern 4: Settings Scene with SettingsAccess
**What:** Use SettingsAccess library to programmatically open Settings from MenuBarExtra.
**When to use:** When you need a "Settings..." menu item in MenuBarExtra.
**Example:**
```swift
// Source: SettingsAccess GitHub documentation
import SettingsAccess

struct MenuBarContentView: View {
    @Environment(\.openSettingsLegacy) private var openSettingsLegacy

    var body: some View {
        VStack {
            Toggle("Enabled", isOn: $appState.isEnabled)
            Divider()
            Button("Settings...") {
                try? openSettingsLegacy()
            }
            .keyboardShortcut(",", modifiers: .command)
            Divider()
            Button("Quit") {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: .command)
        }
        .padding()
        .openSettingsAccess()  // Required modifier
    }
}
```

### Anti-Patterns to Avoid
- **Using NSApp.sendAction for Settings:** Deprecated in macOS 14 Sonoma. Use SettingsAccess or @Environment(\.openSettings) instead.
- **Using SettingsLink in MenuBarExtra:** Does not work reliably. Use programmatic approach with SettingsAccess.
- **Forgetting LSUIElement:** App will appear in Dock without it, confusing for menu bar utilities.
- **Complex views in .menu style:** Only simple text/buttons work. Use .window style for sliders.

## Don't Hand-Roll

Problems that look simple but have existing solutions:

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Menu bar icon management | Custom NSStatusItem wrapper | SwiftUI MenuBarExtra | Native, declarative, handles lifecycle |
| Preference persistence | Custom file storage | @AppStorage / UserDefaults | Built-in, automatic UI binding, battle-tested |
| Opening Settings scene | Custom window management | SettingsAccess library | Handles macOS version quirks, dock policy toggling |
| Icon state changes | Manual NSImage management | MenuBarExtra systemImage parameter | Automatic updates from state |

**Key insight:** SwiftUI MenuBarExtra (macOS 13+) eliminates hundreds of lines of AppKit boilerplate. The only complexity is Settings scene access, which SettingsAccess handles.

## Common Pitfalls

### Pitfall 1: NSStatusItem Memory Management (if using AppKit fallback)
**What goes wrong:** Menu bar icon disappears randomly or app crashes.
**Why it happens:** NSStatusItem must be stored as a property; local variables get deallocated.
**How to avoid:** Not applicable if using SwiftUI MenuBarExtra (handles this automatically). If using AppKit: store as instance property.
**Warning signs:** Icon appears briefly then vanishes.

### Pitfall 2: SettingsLink Doesn't Work in MenuBarExtra
**What goes wrong:** "Settings..." button does nothing when clicked.
**Why it happens:** SettingsLink assumes traditional window context. Menu bar apps lack proper activation state.
**How to avoid:** Use SettingsAccess library with `openSettingsLegacy()` environment action.
**Warning signs:** Button click has no visible effect; no Settings window appears.

### Pitfall 3: Settings Scene Declaration Order
**What goes wrong:** openSettings() or openSettingsLegacy() silently fails.
**Why it happens:** SwiftUI requires specific scene ordering for environment propagation. Window scene must be declared before Settings scene.
**How to avoid:** Declare MenuBarExtra before Settings in the App body, or add a hidden Window scene if needed.
**Warning signs:** Settings action fires but no window appears.

### Pitfall 4: Missing LSUIElement
**What goes wrong:** App appears in Dock, confusing users expecting menu-bar-only app.
**Why it happens:** Default app behavior includes Dock presence.
**How to avoid:** Add to Info.plist: `<key>LSUIElement</key><true/>`
**Warning signs:** Dock icon visible alongside menu bar icon.

### Pitfall 5: No Quit Button in Menu
**What goes wrong:** Users can't quit the app without Force Quit.
**Why it happens:** With LSUIElement=true, no Dock menu exists for right-click > Quit.
**How to avoid:** Always include a "Quit" button in the MenuBarExtra content.
**Warning signs:** Users report inability to close the app.

### Pitfall 6: Slider Step Precision Issues
**What goes wrong:** Slider shows values like 0.20000000001 instead of 0.20.
**Why it happens:** Floating-point arithmetic in Swift.
**How to avoid:** Use formatting when displaying: `Text("\(Int(duckLevel * 100))%")` or round values.
**Warning signs:** Ugly decimal numbers in UI.

## Code Examples

Verified patterns from official sources and community best practices:

### Complete MenuBarExtra App Structure
```swift
// Source: Apple Documentation + SettingsAccess patterns
import SwiftUI
import SettingsAccess

@main
struct MuteBitchApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        MenuBarExtra(
            "Mute Bitch",
            systemImage: appState.isEnabled ? "waveform.circle.fill" : "waveform.circle"
        ) {
            MenuBarContentView(appState: appState)
                .openSettingsAccess()
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(appState: appState)
        }
    }
}
```

### Menu Content with Toggle and Settings
```swift
// Source: Community patterns for menu bar utilities
struct MenuBarContentView: View {
    @Bindable var appState: AppState
    @Environment(\.openSettingsLegacy) private var openSettingsLegacy

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Detection Enabled", isOn: $appState.isEnabled)
                .toggleStyle(.switch)

            Divider()

            Button("Settings...") {
                try? openSettingsLegacy()
            }
            .keyboardShortcut(",", modifiers: .command)

            Divider()

            Button("Quit Mute Bitch") {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: .command)
        }
        .padding()
        .frame(width: 200)
    }
}
```

### Settings View with Duck Level Slider
```swift
// Source: SwiftUI Slider documentation + step parameter
struct SettingsView: View {
    @Bindable var appState: AppState

    var body: some View {
        Form {
            Section("Volume Control") {
                VStack(alignment: .leading) {
                    Text("Duck Level: \(Int(appState.duckLevel * 100))%")
                    Slider(value: $appState.duckLevel, in: 0...1, step: 0.05)
                    Text("Volume will be reduced to this level when speech is detected")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 350, height: 150)
    }
}
```

### AppState with UserDefaults Persistence
```swift
// Source: Swift Observation framework + UserDefaults patterns
import Observation

@Observable
final class AppState {
    var isEnabled: Bool {
        didSet { UserDefaults.standard.set(isEnabled, forKey: "isEnabled") }
    }

    var duckLevel: Double {
        didSet { UserDefaults.standard.set(duckLevel, forKey: "duckLevel") }
    }

    init() {
        // Load saved values or use defaults
        self.isEnabled = UserDefaults.standard.object(forKey: "isEnabled") as? Bool ?? true
        self.duckLevel = UserDefaults.standard.object(forKey: "duckLevel") as? Double ?? 0.20
    }
}
```

### Info.plist Configuration
```xml
<!-- Source: Apple Documentation -->
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- Hide from Dock (menu bar only app) -->
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
```

## SF Symbol Recommendations

For the menu bar icon representing audio/speech detection:

| State | Recommended Symbol | Alternative |
|-------|-------------------|-------------|
| Enabled | `waveform.circle.fill` | `speaker.wave.2.circle.fill` |
| Disabled | `waveform.circle` | `speaker.slash.circle` |

**Why waveform:** Suggests audio/speech detection without implying volume control (speaker) or music.

**Template images:** SF Symbols used in menu bar automatically adapt to light/dark mode when used with MenuBarExtra's systemImage parameter.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| NSStatusBar + NSStatusItem | SwiftUI MenuBarExtra | macOS 13 (2022) | Declarative, less boilerplate |
| NSApp.sendAction for Settings | SettingsAccess / @Environment(\.openSettings) | macOS 14 (2023) | Old method deprecated |
| ObservableObject + @Published | @Observable macro | Swift 5.9 / macOS 14 (2023) | Simpler syntax, automatic tracking |
| SMLoginItemSetEnabled | SMAppService | macOS 13 (2022) | Old API deprecated |

**Deprecated/outdated:**
- `NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)` - Broken in macOS 14+
- `SettingsLink` in MenuBarExtra - Does not work reliably; use SettingsAccess instead
- `ObservableObject` for simple state - Still works but @Observable is preferred for macOS 14+

## Open Questions

Things that couldn't be fully resolved:

1. **macOS 26 (Tahoe) compatibility**
   - What we know: Some reports that openSettings() approach may have issues on macOS 26
   - What's unclear: Whether SettingsAccess 2.1.0 addresses this
   - Recommendation: Target macOS 13+ for now; monitor SettingsAccess updates for macOS 26 fixes

2. **@Observable vs @AppStorage together**
   - What we know: Both work, but mixing them can lead to sync issues
   - What's unclear: Best practice when you need both reactive UI and persistence
   - Recommendation: Use @Observable with manual UserDefaults sync in didSet, OR use pure @AppStorage if logic is simple

## Sources

### Primary (HIGH confidence)
- [Apple MenuBarExtra Documentation](https://developer.apple.com/documentation/swiftui/menubarextra) - Scene API reference
- [Apple @AppStorage Documentation](https://developer.apple.com/documentation/swiftui/appstorage) - Property wrapper reference
- [Apple Settings Scene Documentation](https://developer.apple.com/documentation/swiftui/settings) - Settings scene reference
- [SettingsAccess GitHub](https://github.com/orchetect/SettingsAccess) - v2.1.0, MIT license

### Secondary (MEDIUM confidence)
- [nilcoalescing.com - Build a macOS menu bar utility](https://nilcoalescing.com/blog/BuildAMacOSMenuBarUtilityInSwiftUI/) - Complete tutorial with code examples
- [sarunw.com - SwiftUI MenuBarExtra](https://sarunw.com/posts/swiftui-menu-bar-app/) - Practical implementation guide
- [steipete.me - Opening Settings from Menu Bar Apps](https://steipete.me/posts/2025/showing-settings-from-macos-menu-bar-items) - Deep dive on Settings scene challenges
- [cindori.com - Hands-on Menu Bar with SwiftUI](https://cindori.com/developer/hands-on-menu-bar) - Window vs menu style comparison

### Tertiary (LOW confidence)
- Community patterns from WebSearch - General best practices for 2026 macOS development

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - Native Apple frameworks, well-documented
- Architecture: HIGH - Established SwiftUI patterns for menu bar apps
- Pitfalls: HIGH - Well-documented issues with Settings scene access
- Code examples: HIGH - Verified against official documentation

**Research date:** 2026-02-05
**Valid until:** 2026-05-05 (90 days - stable platform, unlikely to change significantly)
