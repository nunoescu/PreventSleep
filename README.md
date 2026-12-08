# PreventSleep

<p align="center">
  <img src="docs/icon.png" width="128" alt="PreventSleep app icon">
</p>

<p align="center">
  A tiny macOS menu bar utility that keeps your Mac and display awake.
</p>

<p align="center">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-black?logo=apple&logoColor=white">
  <img alt="Swift 5" src="https://img.shields.io/badge/Swift-5-orange?logo=swift&logoColor=white">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-blue"></a>
  <a href="https://github.com/nunoescu/PreventSleep/actions/workflows/build.yml"><img alt="Build status" src="https://github.com/nunoescu/PreventSleep/actions/workflows/build.yml/badge.svg"></a>
</p>

---

PreventSleep lives in the menu bar and toggles a pair of power-management
assertions: one stops macOS from idle-sleeping, the other keeps the display on.
Useful for downloads, long builds, presentations or remote sessions.

<p align="center">
  <img src="docs/screenshot-off.png" width="300" alt="PreventSleep menu with sleep prevention off">
  <img src="docs/screenshot-on.png" width="300" alt="PreventSleep menu with sleep prevention on">
  <br>
  <sub>Real menu bar screenshots: off (left) and on (right).</sub>
</p>

## Features

- **One-click toggle** from the menu bar — no Dock icon, no window.
- **System and display stay awake** while enabled.
- **Timed sessions** — keep the Mac awake for 15 minutes, 30 minutes, 1 hour
  or 2 hours, with a live countdown in the menu bar.
- **Start at Login** using the modern `SMAppService` API.
- **Native and dependency-free** — SwiftUI, AppKit, IOKit and ServiceManagement.
- **Graceful failure** — if an assertion cannot be created, the app reports it
  instead of pretending to be on.

## How it works

| File | Responsibility |
| --- | --- |
| `PreventSleepApp.swift` | Menu bar item, menu, timers and app lifecycle |
| `SleepPreventer.swift` | Creates and releases the `IOPMAssertion`s |
| `CountdownFormatter.swift` | Formats the remaining time of timed sessions |
| `LoginItem.swift` | Registers the app as a login item |

The core is two calls to `IOPMAssertionCreateWithName`:

- `kIOPMAssertionTypePreventUserIdleSystemSleep` keeps the Mac awake.
- `kIOPMAssertionTypePreventUserIdleDisplaySleep` keeps the screen on.

Both assertions are released when you toggle the app off or quit it.

## Requirements

- macOS 14 Sonoma or later
- Xcode 15 or later (to build from source)

## Build and run

The quickest way is to open the project in Xcode and press **Run**:

```bash
open PreventSleep.xcodeproj
```

Or build from the command line:

```bash
xcodebuild \
  -project PreventSleep.xcodeproj \
  -scheme PreventSleep \
  -configuration Release \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  build
```

For daily use, copy `PreventSleep.app` to `/Applications` so **Start at Login**
works reliably.

Prebuilt universal builds are attached to the
[latest release](https://github.com/nunoescu/PreventSleep/releases/latest).
They are not notarized, so on first launch use **right-click → Open**.

## Tests

The project ships with 10 unit tests covering the assertion lifecycle and the
countdown formatter:

```bash
xcodebuild test \
  -project PreventSleep.xcodeproj \
  -scheme PreventSleep \
  -destination 'platform=macOS'
```

## Usage

1. Launch the app. A cup icon appears in the menu bar.
2. Click it and choose **Keep Mac Awake**.
3. The icon fills in and the status changes to **Awake: ON**.
4. For a limited session, use **Keep Awake For** and pick a duration. The menu
   bar shows the remaining time and the app stops by itself when it reaches zero.
5. Toggle **Keep Mac Awake** again to let the Mac sleep normally.

## License

Released under the [MIT License](LICENSE). © 2026 Nuno.
