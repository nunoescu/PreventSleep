# Changelog

All notable changes to PreventSleep are documented here.

## [1.2.0] - 2026-12-08

### Added

- Injectable `PowerAssertionClient` so failure and retry paths can be tested
  without provoking real IOKit failures.
- `SessionTimer` with an injectable clock and scheduler, plus unit tests for
  deadline calculation, countdown ticks, expiration, restart and cancellation.
- Login-item controller with explicit handling for macOS's
  `.requiresApproval` state and a helpful System Settings message.
- Dynamic accessibility label, value, help text and tooltip for the menu bar
  item, plus a **⌘T** shortcut while the menu is open.
- Timed-session screenshot, uninstall instructions, limitations, compatibility
  table and test coverage notes in the README.

### Changed

- The test suite grew from 10 to 24 tests.
- `LoginItem` is now an injectable instance instead of a static wrapper.

## [1.1.0] - 2026-12-08

### Added

- Timed sessions for 15 minutes, 30 minutes, 1 hour and 2 hours, with a live
  countdown in the menu bar.
- Real menu bar screenshots in the README.
- CI that builds and runs the full test suite.

### Changed

- The test suite grew from 5 to 10 tests.

## [1.0.0] - 2026-12-08

### Added

- Menu bar toggle backed by IOKit power assertions.
- System-sleep and display-sleep prevention.
- Start at Login using `SMAppService`.
- Universal ad-hoc release build and basic unit tests.
