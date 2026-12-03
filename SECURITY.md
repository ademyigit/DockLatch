# Security & Privacy Policy

## Privacy & Security Guarantees

**DockLatch** requires macOS Accessibility (*Device Control and Data Access* on macOS 27+) permission solely to keep the Dock anchored to your chosen display. We take user trust seriously and enforce the following strict design guarantees:

- **Zero Keylogging:** `EdgeGuardTap` subscribes **only** to pointer movement events (`mouseMoved`, `leftMouseDragged`, `rightMouseDragged`, `otherMouseDragged`). It never registers for `keyDown` or `keyUp` events. The optional `⌃⌥L` toggle shortcut uses macOS's Carbon `RegisterEventHotKey` API, which notifies the app only when that exact key combination is pressed—never any other keystroke.
- **Zero Network Access:** DockLatch contains no networking code, no update-check pings, no analytics, and no telemetry.
- **Zero Content Inspection:** DockLatch never reads your clipboard, files, screen pixels, or window contents. Its Accessibility observer attaches exclusively to Apple's `com.apple.dock` process to read the Dock's position and size.
- **Safe Permission Revocation:** If you revoke Accessibility permission in System Settings at any time, DockLatch detects the change within 2 seconds and cleanly tears down its `CGEventTap` and `AXObserver`.
- **Memory-Safe Event Callbacks:** The background `CGEventTap` retains its owner for the full lifetime of its `CFRunLoop` and invalidates the Mach port before releasing, preventing dangling-pointer callbacks.

## Reporting a Vulnerability

If you discover a security or safety issue in DockLatch:

1. Please **do not** open a public GitHub issue with exploit details.
2. Use GitHub's **Private Vulnerability Reporting** (Security tab → *Report a vulnerability*) on this repository, or contact the maintainers directly.
3. Include macOS version, steps to reproduce, and any relevant logs. We aim to acknowledge reports within 72 hours.
