# Contributing to DockLatch

Thank you for considering contributing to **DockLatch**!

## Development Setup

DockLatch is a pure Swift Package Manager project targeting macOS 14+ (verified on macOS 27.0.1 / Swift 6.4). Xcode is **not** required—macOS Command Line Tools (`swift`) are sufficient.

```bash
# Run unit tests (with Xcode)
swift test

# Run unit tests with Command Line Tools only (no Xcode required)
swift test --disable-xctest -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing

# Build release .app bundle into dist/DockLatch.app
./scripts/build-app.sh
```

## Architecture & Security Guidelines

- **`Sources/DockLatchCore`**: Keep all coordinate math, display fingerprinting, edge-guard decisions, and pure state models free of AppKit UI or TCC permission dependencies so everything remains 100% unit-testable.
- **`Sources/DockLatchApp`**: Contains macOS system integrations (`CGEventTap`, `AXObserver`, `NSScreen`, `SMAppService`, Carbon `RegisterEventHotKey`) and the SwiftUI `MenuBarExtra` interface.
- **Privacy Guarantee**: Never add network calls, telemetry, or keyboard `CGEventTap` masks (`keyDown`/`keyUp`). See [SECURITY.md](SECURITY.md).
- **Localization**: Add English (`en`), Turkish (`tr`), Simplified Chinese (`zh-Hans`), and French (`fr`) strings for any new user-facing copy in `Sources/DockLatchApp/Localization/AppStrings.swift`.
- **Swift 6 Concurrency**: Maintain strict `Sendable` / `@MainActor` safety and avoid blocking the `CGEventTap` callback thread.

## Pull Requests

1. Fork the repository and create a feature branch (`git checkout -b feat/my-feature`).
2. Add or update unit tests in `Tests/DockLatchCoreTests/` for core logic changes.
3. Ensure tests and `./scripts/build-app.sh` succeed cleanly.
4. Open a Pull Request describing what changed and why.
