# MacPulse

A native, lightweight macOS system monitor, network tracker, and disk cleaner built with **Swift 6**, **SwiftUI**, **AppKit**, and **WidgetKit** — with zero third-party dependencies.

MacPulse runs quietly in the background to give you real-time visibility into your Mac's performance, power draw, thermals, network usage, and storage — from the main window, a compact Menu Bar strip, desktop widgets, or a Dynamic Island–style Notch overlay.

---

## Features

### Real-Time Dashboard
- **CPU:** Total usage, User / System / Idle breakdown, live sparkline history, and per-core utilization bars.
- **Memory (RAM) & Unified Memory Pressure:** Active, Wired, Compressed, and Available memory plus macOS native memory pressure status (`Normal`, `Warning`, `Critical`).
- **Disk (SSD):** Capacity usage and live Read / Write I/O throughput.
- **Network:** Live Download (`↓`) and Upload (`↑`) rates plus cumulative transfer totals.
- **Graphics (GPU):** GPU utilization, allocated memory, and Metal working-set budget.
- **Battery & Power:** Charge level, charging/discharging power in **Watts (W)**, battery health (%), cycle count, and estimated time remaining.
- **Thermal Sensors & Cooling (AppleSMC):** Native hardware temperature readings (CPU, GPU, SSD/NAND, Battery, Enclosure), fan speeds (**RPM**, min–max range, speed %), and clean passive-cooling detection on fanless Macs — no root privileges required.

### Per-App & Per-Process Monitor
- Sortable, searchable table of all running apps and processes showing **CPU**, **Energy Impact**, **RAM**, **Disk I/O**, and **Network (`↓ / ↑`)**.
- **Energy Impact per-app:** Composite score combining CPU usage, package idle wakeups, storage I/O, and network activity.
- **Running Apps Grouping:** Collapse/expand multi-process apps (browsers, Electron apps, Xcode, etc.) into a single parent row with aggregated totals.
- Quick filters (*All*, *Applications*, *High Usage*) and safe actions (*Reveal in Finder*, *Quit*, *Force Quit* with confirmation).

### Smart Notch UI (Dynamic Island) & Alerts
- Hardware-notch-aligned overlay that expands on hover to show live CPU, RAM, Disk, and Network tiles.
- **Automatic Smart Alerts:** Surfaces non-intrusive banners for sustained high CPU (> 90% for 15 s), low disk space, low battery (≤ 15% while discharging), and unresponsive (*Not Responding*) apps.
- **Non-Notch Fallback:** Automatically adapts into a floating capsule below the Menu Bar on external monitors or non-notch Macs.

### Compact Menu Bar & Desktop Widgets
- **Unified Menu Bar Strip:** All enabled metrics (CPU, RAM, Disk, Network) render inside a single tight Menu Bar item so icons stay grouped together without colliding with the Notch.
- Supports compact text or **live sparklines**, percentage or GB capacity formatting, leading/trailing text alignment, and a quick-glance popover.
- **Desktop Widgets (WidgetKit):** Native macOS desktop widgets for single metrics or an all-in-one system overview.

### Timeline (“What Ate My Resources?”)
- Lightweight **1h / 24h** circular history buffer saved locally.
- Scrub through past CPU, RAM, or battery spikes and see which process caused them — even after the process has already exited.

### Network Monitor & Daily / Monthly Data Usage
- **Live Connections:** Active per-process TCP/UDP sockets (local/remote hosts, ports, connection states) plus Wi-Fi signal strength (RSSI), link speed, channel, and one-click copyable local & public IP.
- **Daily & Monthly Transfer Stats:** Background per-app download/upload tracker aggregated by **Today** and **This Month** (ideal for tethering / metered connections), persisted locally for up to 90 days.

### Disk Scanner & Visual Treemap
- Scan your Home folder, Downloads, Desktop, Documents, Applications, or any custom directory.
- **Interactive Disk Map (Treemap):** DaisyDisk-style squarified treemap with drill-down navigation, breadcrumb trail, and instant hover inspector.
- **Large Files & Folders List:** Filter by size threshold and file category (Video, Images, Archives, DMG/App, Documents, Audio, Other).
- Safe file actions: **Quick Look**, **Reveal in Finder**, and **Move to Trash** (never permanent deletion without macOS Trash).

### Developer & System Cache Cleaner
- Scans and safely cleans App Caches (`~/Library/Caches`), System & App Logs (`~/Library/Logs`), Xcode & Dev Tools (`DerivedData`, SwiftPM, Simulators), Package Managers (Homebrew, npm, pnpm, Yarn, pip, CocoaPods), and old `.dmg`/`.pkg` installers in Downloads.
- Pre-selects safe-to-regenerate caches while keeping installers unchecked by default; everything is moved safely to the macOS Trash.

### Appearance, Languages & In-App Updates
- **3 Appearance Modes:** **Minimalist** (default translucent macOS glass following system light/dark), **Minimalist Light**, and **Gaming Dark** (obsidian dark with purple-blue gradient accents).
- **Bilingual UI:** **English** (default) and **Polish**, switchable live in Settings.
- **Built-in GitHub Releases Updater:** Checks for new releases, downloads the `.dmg` with a progress bar, and opens the installer in one click.

---

## Installation

1. Download the latest `MacPulse-x.y.z.dmg` from [GitHub Releases](../../releases/latest).
2. Open the `.dmg` and drag **MacPulse** into your **Applications** folder.
3. **First Launch (unsigned / ad-hoc build):** Since MacPulse is not notarized with a paid Apple Developer certificate, macOS Gatekeeper may warn you on first launch:
   - Right-click **MacPulse.app → Open → Open**, or
   - Go to **System Settings → Privacy & Security → Open Anyway**, or
   - Run in Terminal:
     ```bash
     xattr -dr com.apple.quarantine /Applications/MacPulse.app
     ```
4. *(Optional)* Grant **Full Disk Access** in **System Settings → Privacy & Security → Full Disk Access** if you want the Disk Scanner and Cache Cleaner to inspect protected directories.

### Requirements
- **macOS 15.0 (Sequoia)** or later
- Apple Silicon (M1 / M2 / M3 / M4) or Intel Mac

---

## Development & Building from Source

### Run Unit Tests (Swift Testing)
```bash
swift test
```
*(If your active developer directory points to Command Line Tools instead of Xcode, prefix with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.)*

### Build the Xcode Project
```bash
xcodebuild build \
  -project MacPulse.xcodeproj \
  -scheme MacPulse \
  -configuration Debug \
  -destination "platform=macOS" \
  CODE_SIGN_IDENTITY="-"
```

### Build a Release DMG
```bash
scripts/build-dmg.sh 1.1.0
# Output: build/MacPulse-1.1.0.dmg
```

### Publishing a New Release
Tagging and pushing a version automatically triggers [`.github/workflows/release.yml`](.github/workflows/release.yml), which builds the Release `.dmg` on `macos-latest` and publishes a GitHub Release using `RELEASE_NOTES.md`:

```bash
git tag -a v1.3.1 -m "MacPulse v1.3.1"
git push origin main v1.3.1
```

---

## Project Structure

```text
Sources/
├── MacPulse/          # App entry point, window & Menu Bar / Notch orchestration
├── MacPulseCore/      # Core library (Swift 6)
│   ├── Dashboard/     # Dashboard cards, Battery & Thermal, SMC Sensors & Fans
│   ├── DesignSystem/  # Themes (Minimalist, Light, Gaming Dark), GlassCard, charts
│   ├── DiskScanner/   # Large file scanner, Quick Look, Squarified Treemap
│   ├── JunkCleaner/   # Developer & system cache cleaner
│   ├── Localization/  # English & Polish localization helpers
│   ├── MenuBar/       # Unified Menu Bar strip, sparklines, popover
│   ├── Models/        # CPU, RAM, Memory Pressure, Disk, Network, GPU, Battery, Thermal
│   ├── Network/       # Live TCP/UDP connections, Wi-Fi status, daily/monthly data usage
│   ├── Notch/         # Dynamic Island NSPanel, NotchShape, smart alert evaluator
│   ├── Processes/     # Per-process CPU, Energy Impact, RAM, Disk I/O, Network & grouping
│   ├── Services/      # Native Mach / sysctl / IOKit / Metal / AppleSMC collectors
│   ├── Settings/      # Settings screen
│   ├── Shell/         # Main window navigation & sidebar
│   ├── Timeline/      # 1h / 24h resource history & spike culprit attribution
│   ├── Updates/       # GitHub Releases in-app updater
│   └── Widgets/       # Shared snapshot store & settings
└── MacPulseWidgets/   # WidgetKit desktop widget extension
Tests/
└── MacPulseTests/     # Swift Testing unit test suite (105+ tests)
```
