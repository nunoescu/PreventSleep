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
  <img src="docs/screenshot-off.png" width="230" alt="PreventSleep menu with sleep prevention off">
  <img src="docs/screenshot-on.png" width="230" alt="PreventSleep menu with sleep prevention on">
  <img src="docs/screenshot-timer.png" width="230" alt="PreventSleep menu with a timed session counting down">
  <br>
  <sub>Real menu bar screenshots: off, on and a timed session with countdown.</sub>
</p>

## Features

- **One-click toggle** from the menu bar — no Dock icon, no window.
- **System and display stay awake** while enabled.
- **Timed sessions** — keep the Mac awake for 15 minutes, 30 minutes, 1 hour
  or 2 hours, with a live countdown in the menu bar.
- **Start at Login** using the modern `SMAppService` API, including a clear
  message when macOS requires manual approval.
- **Native and dependency-free** — SwiftUI, AppKit, IOKit and ServiceManagement.
- **Graceful failure** — if an assertion cannot be created, the app reports it
  instead of pretending to be on.

## How it works

| File | Responsibility |
| --- | --- |
| `PreventSleepApp.swift` | Menu bar item, menu, app lifecycle and accessibility labels |
| `SleepPreventer.swift` | Creates and releases the `IOPMAssertion`s; accepts an injectable client for tests |
| `SessionTimer.swift` | Timed-session deadline, countdown ticker and automatic stop; clock and scheduler are injectable |
| `CountdownFormatter.swift` | Formats the remaining time of timed sessions |
| `LoginItem.swift` | Registers the app as a login item through an injectable `SMAppService` wrapper |

The core is two calls to `IOPMAssertionCreateWithName`:

- `kIOPMAssertionTypePreventUserIdleSystemSleep` keeps the Mac awake.
- `kIOPMAssertionTypePreventUserIdleDisplaySleep` keeps the screen on.

Both assertions are released when you toggle the app off, when a timed session
ends, or when the app quits.

## Requirements

- macOS 14 Sonoma or later
- Xcode 15 or later (to build from source)

## Install a prebuilt release

1. Download the latest `PreventSleep-*.zip` from the
   [releases page](https://github.com/nunoescu/PreventSleep/releases/latest).
2. Unzip it and drag `PreventSleep.app` into `/Applications`.
3. Because the release is **not notarized**, macOS may block the first launch.
   Right-click the app → **Open** → **Open** to confirm.
4. Optionally enable **Start at Login** from the menu.

The release is universal (`x86_64` + `arm64`) and ad-hoc signed. If your
organization requires notarized software, build from source or sign the app
with your own Developer ID.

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

## Tests

The project ships with **24 unit tests** covering the assertion lifecycle,
failure and retry paths, timed-session lifecycle, login-item handling and the
countdown formatter:

```bash
xcodebuild test \
  -project PreventSleep.xcodeproj \
  -scheme PreventSleep \
  -destination 'platform=macOS'
```

The test suite uses injectable fakes instead of provoking real IOKit or
ServiceManagement failures. It covers:

- system-assertion failure, display-assertion failure and retry after a failure;
- assertion release when stopping, starting twice and stopping twice;
- deadline calculation, countdown ticks, expiration, restart and cancellation;
- login-item registration, unregistration, approval-required state and errors;
- countdown formatting at boundaries.

## Usage

1. Launch the app. A cup icon appears in the menu bar.
2. Click it and choose **Keep Mac Awake**. You can also press **⌘T** while the
   menu is open.
3. The icon fills in and the status changes to **Awake: ON**.
4. For a limited session, use **Keep Awake For** and pick a duration. The menu
   bar shows the remaining time and the app stops by itself when it reaches zero.
5. Toggle **Keep Mac Awake** again to let the Mac sleep normally.

## Compatibility and verification

| Environment | Status |
| --- | --- |
| macOS 15, Intel (GitHub Actions) | Build and 24 tests pass on every push |
| macOS 27, Apple silicon (local development) | Build, tests and manual menu smoke test |
| macOS 14 | Minimum deployment target; not manually verified |

The app targets macOS 14 and does not use APIs newer than that. Clean-machine
installation with Gatekeeper and notarization has not been verified.

## What it does not do

- It does **not** override a manual sleep, closing the lid, low-power mode,
  thermal protection or an MDM policy that forces sleep.
- It only prevents **idle** sleep while the app is running and enabled.
- It does **not** run in the Dock or show a main window; it is a menu bar app.
- It does **not** update itself automatically. Check the releases page for new
  versions.

## Uninstall

1. Turn off **Start at Login** from the menu.
2. Quit PreventSleep.
3. Delete `PreventSleep.app` from `/Applications`.
4. If macOS still lists it under **System Settings → General → Login Items**,
   remove the entry there.

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## License

Released under the [MIT License](LICENSE). © 2026 Nuno.
