<h1 align="center">DockLatch</h1>

<p align="center">
  <a href="https://github.com/ademyigit/DockLatch/releases/latest"><img src="https://img.shields.io/github/v/release/ademyigit/DockLatch?label=Download&color=0A84FF" alt="Download Latest Release" /></a>
  <a href="https://www.apple.com/macos/"><img src="https://img.shields.io/badge/macOS-14%2B%20(verified%20on%2027.0.1)-blue.svg" alt="macOS" /></a>
  <a href="https://swift.org/"><img src="https://img.shields.io/badge/Swift-6.0%2B-orange.svg" alt="Swift" /></a>
  <a href="SECURITY.md"><img src="https://img.shields.io/badge/Privacy-Zero%20Telemetry%20%7C%20Zero%20Keylogging-brightgreen.svg" alt="Privacy" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-green.svg" alt="License: MIT" /></a>
</p>

<p align="center">
  <img src="Assets/Hero.png" alt="DockLatch — Your Dock. Your Display." width="100%" />
</p>

**DockLatch** is a lightweight, privacy-first, open-source macOS menu bar utility written in native Swift & SwiftUI that latches the macOS Dock to **any display of your choice** and stops it from accidentally jumping to other monitors.

---

## Features

<p align="center">
  <img src="Assets/Features.png" alt="DockLatch feature overview: one-click display locking, hybrid protection, temporary bypass and global shortcut, and privacy-first design" width="100%" />
</p>

- **Lock to Any Display:** Pin the Dock to your built-in display or any external monitor with a single click—complete with an interactive visual display layout map.
- **Dual-Layer Hybrid Protection:**
  - **Preventive Edge Guard (`CGEventTap`):** Intercepts outward edge-push gestures on the exposed Dock edge (configurable **1.0–5.0 pt** buffer) of non-locked displays without blocking bottom-edge buttons, status bars, or cursor movement between vertically stacked monitors.
  - **Reactive Auto-Recovery (`AXObserver` + `NSScreen.visibleFrame`):** Automatically returns the Dock to your chosen display after sleep/wake, monitor reconnects, or Space changes—even when Dock Auto-Hide is enabled—and never interrupts an active drag-and-drop.
- **Per-Setup Monitor Profiles:** Automatically remembers your preferred locked monitor per multi-monitor arrangement (e.g., Home 2-monitor setup vs Office 3-monitor setup) using CoreGraphics UUID fingerprinting.
- **Customizable Temporary Bypass Key:** Hold your preferred modifier key (`⌥ Option`, `⌃ Control`, `⇧ Shift`, `⌘ Command`, or `Off`) to intentionally pull the Dock to another display anytime.
- **Zero-Keylogging Global Hotkey (`⌃⌥L`):** Toggle the Dock lock on/off from anywhere using Carbon `RegisterEventHotKey` without observing arbitrary keystrokes.
- **Multilingual UI (EN / TR / 简体中文 / Français):** Follows your macOS language automatically, or switch between **English**, **Turkish**, **Simplified Chinese**, and **French** anytime.
- **All Dock Orientations:** Supports Bottom, Left, and Right Dock positions.
- **No Xcode Required:** Pure Swift Package Manager project with a one-command `.app` bundle builder.

---

## Privacy & Security

DockLatch is intentionally small, auditable, and privacy-first:
- **No keylogging** (pointer-movement `CGEventTap` only; never listens to `keyDown`/`keyUp`).
- **No network calls, no analytics, no telemetry.**
- **No screen recording, clipboard, or window content inspection.**

See [SECURITY.md](SECURITY.md) for the full security design and vulnerability reporting policy.

---

## Requirements

- **macOS 14.0+** — Universal Binary (**Apple Silicon & Intel**, verified on macOS 27.x / Swift 6.4)
- **Accessibility / Device Control & Data Access Permission**
- **macOS "Displays have separate Spaces"** enabled (*System Settings → Desktop & Dock → Mission Control*)

> [!IMPORTANT]
> **macOS 27+ Permission Guide (*Device Control and Data Access* / *System & App Protection Override*):**
>
> On macOS 27+, Apple displays a broad warning dialog titled **"Your Mac will not be able to protect your data from 'DockLatch'"** listing 5 system/data categories with separate **`OK`** buttons and an **"Allow System & App Protection Override"** button at the bottom left.
>
> - **What you must allow:** Click **`OK`** on **all five items** and then click **"Allow System & App Protection Override"** for **DockLatch** itself. Scoping permission *only* to `/System/Library/CoreServices/Dock.app` does **not** work because macOS blocks global pointer `CGEventTap` access under per-app overrides.
> - **Why Apple asks for this:** macOS does not provide a narrower OS permission for pointer-only `CGEventTap` or a native "Lock Dock to Display" setting, so Apple bundles it into this broad override dialog.
> - **What DockLatch actually accesses:** **Nothing outside the Dock and mouse edges.** DockLatch contains zero networking code, zero keylogging (`EdgeGuardTap.swift` subscribes only to pointer movement), and never reads your photos, files, clipboard, or other apps. See [SECURITY.md](SECURITY.md) to verify.
> - **When updating DockLatch:** Because pre-built open-source releases are ad-hoc signed (without a paid Apple Developer ID), macOS invalidates the previous TCC permission entry when you replace `DockLatch.app` with a newer version. After updating, remove the old DockLatch entry in System Settings and re-grant permission once.

---

## Installation

### Option A — Install via Homebrew (Recommended)

```bash
brew tap ademyigit/tap
brew install --cask docklatch
```

> **Note:** On newer Homebrew versions, if prompted about trusting a third-party tap, run `brew trust ademyigit/tap` once before installing. If macOS Gatekeeper warns on first launch, run `xattr -cr /Applications/DockLatch.app` once (or click **Open Anyway** in *System Settings → Privacy & Security*).

To update later:
```bash
brew upgrade --cask docklatch
```

### Option B — Download Pre-Built App

1. Download the latest `DockLatch-v*.zip` from [**GitHub Releases**](https://github.com/ademyigit/DockLatch/releases/latest).
2. Unzip and move **`DockLatch.app`** into your **`/Applications`** folder.
3. Launch **DockLatch** and grant **Accessibility** (*Device Control and Data Access* on macOS 27+) permission when prompted.

> [!NOTE]
> **Seeing `"DockLatch" Not Opened` / *"Apple could not verify DockLatch is free of malware"*?**
>
> This is macOS Gatekeeper's standard warning for free, open-source apps that are not notarized with a paid ($99/year) Apple Developer account. Every release ZIP is built transparently by [GitHub Actions](.github/workflows/release.yml) directly from this repository's source code and published with a `SHA256SUMS.txt` checksum.
>
> **How to open it (choose either method):**
>
> - **Option 1 — System Settings (No Terminal):**
>   1. Click **Done** (*Bitti*) on the warning dialog (do **not** click *Move to Trash*).
>   2. Open **System Settings → Privacy & Security** (*Sistem Ayarları → Gizlilik ve Güvenlik*).
>   3. Scroll down to the **Security** section — you will see *"DockLatch was blocked to protect your Mac"*.
>   4. Click **Open Anyway** (*Yine de Aç*), authenticate, and click **Open**.
>
> - **Option 2 — Terminal (1 command):**
>   ```bash
>   xattr -cr /Applications/DockLatch.app
>   open /Applications/DockLatch.app
>   ```
>
> - **Option 3 — Build it yourself:** Follow [Build from Source](#build-from-source) below to compile directly on your Mac in one command.

---

## Build from Source

Xcode is **not** required—macOS Command Line Tools (`xcode-select --install`) are enough.

```bash
# 1. Clone the repository
git clone https://github.com/ademyigit/DockLatch.git
cd DockLatch

# 2. Run unit tests (with Xcode)
swift test

# Or with Command Line Tools only (no Xcode required)
swift test --disable-xctest -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing

# 3. Build the standalone Universal (.app for Apple Silicon + Intel) -> dist/DockLatch.app
./scripts/build-app.sh

# (Or fast single-architecture build for local testing)
./scripts/build-app.sh --native

# 4. Launch directly from dist/
open dist/DockLatch.app

# 5. (Optional) Install to /Applications (recommended for Launch at Login)
./scripts/build-app.sh --install
```

### Code Signing & Hardened Runtime
By default, `scripts/build-app.sh` uses ad-hoc signing (`codesign --sign -`). When signing with a Developer ID certificate, the script automatically enables Apple **Hardened Runtime** (`--options runtime --timestamp`):

```bash
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" ./scripts/build-app.sh
```

---

## Architecture

```text
DockLatch/
├── Package.swift
├── Assets/                           # App icon and README showcase visuals
├── Sources/
│   ├── DockLatchCore/                # Pure, 100% unit-testable Swift core
│   │   ├── Models/                   # DisplayIdentifier, SetupFingerprint, LockSettings
│   │   ├── Geometry/                 # Exposed-edge subtraction & relocation point math
│   │   └── Engine/                   # Allocation-free EdgeGuardEngine decision logic
│   └── DockLatchApp/                 # macOS MenuBarExtra SwiftUI app
│       ├── Localization/             # Built-in EN / TR / 简体中文 / Français localization
│       ├── Services/                 # CGEventTap, AXObserver, DockRelocator, GlobalHotKey, SMAppService
│       └── UI/                       # Interactive display arrangement map & popover
├── Tests/DockLatchCoreTests/         # Swift Testing suite for geometry, clamping & profiles
├── scripts/
│   ├── generate-icon.swift           # CoreGraphics + ImageIO AppIcon.icns generator
│   └── build-app.sh                  # Release build, .app bundler & code signing script
├── SECURITY.md                       # Privacy guarantees & vulnerability reporting
└── CONTRIBUTING.md
```

---

## Contributing

Contributions, bug reports, and feature ideas are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a Pull Request.

## License

Released under the [MIT License](LICENSE).
