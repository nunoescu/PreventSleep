import AppKit
import SwiftUI

@main
struct PreventSleepApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let durations: [(title: String, interval: TimeInterval)] = [
        ("15 Minutes", 15 * 60),
        ("30 Minutes", 30 * 60),
        ("1 Hour", 60 * 60),
        ("2 Hours", 2 * 60 * 60),
    ]

    private var statusItem: NSStatusItem!
    private let sleepPreventer = SleepPreventer()

    private var stopTimer: Timer?
    private var countdownTimer: Timer?
    private var deadline: Date?

    private let statusTextItem = NSMenuItem(title: "Awake: OFF", action: nil, keyEquivalent: "")
    private lazy var toggleItem = NSMenuItem(
        title: "Keep Mac Awake",
        action: #selector(toggleSleep),
        keyEquivalent: ""
    )
    private lazy var loginItem = NSMenuItem(
        title: "Start at Login",
        action: #selector(toggleLoginItem),
        keyEquivalent: ""
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.toolTip = "PreventSleep"

        setupMenu()
        updateMenu()
    }

    func applicationWillTerminate(_ notification: Notification) {
        invalidateTimers()
        sleepPreventer.stop()
    }

    private func setupMenu() {
        let menu = NSMenu()

        statusTextItem.isEnabled = false
        menu.addItem(statusTextItem)
        menu.addItem(.separator())

        toggleItem.target = self
        menu.addItem(toggleItem)

        let durationItem = NSMenuItem(title: "Keep Awake For", action: nil, keyEquivalent: "")
        let durationMenu = NSMenu()
        for duration in Self.durations {
            let item = NSMenuItem(
                title: duration.title,
                action: #selector(startTimedSession(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = duration.interval
            durationMenu.addItem(item)
        }
        durationItem.submenu = durationMenu
        menu.addItem(durationItem)

        menu.addItem(.separator())

        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(.separator())

        let aboutItem = NSMenuItem(
            title: "About PreventSleep",
            action: #selector(showAbout),
            keyEquivalent: ""
        )
        aboutItem.target = self
        menu.addItem(aboutItem)

        let quitItem = NSMenuItem(
            title: "Quit PreventSleep",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func toggleSleep() {
        if sleepPreventer.isPreventing {
            stopSession()
        } else {
            startIndefiniteSession()
        }
        updateMenu()
    }

    @objc private func startTimedSession(_ sender: NSMenuItem) {
        guard let interval = sender.representedObject as? TimeInterval else { return }

        if case .failure(let error) = sleepPreventer.start() {
            present(error: error)
            updateMenu()
            return
        }

        invalidateTimers()
        deadline = Date().addingTimeInterval(interval)

        let stop = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
            self?.stopSession()
        }
        RunLoop.main.add(stop, forMode: .common)
        stopTimer = stop

        let countdown = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.updateMenu()
        }
        RunLoop.main.add(countdown, forMode: .common)
        countdownTimer = countdown

        updateMenu()
    }

    @objc private func toggleLoginItem() {
        do {
            try LoginItem.toggle()
        } catch {
            present(error: error)
        }
        updateMenu()
    }

    @objc private func showAbout() {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let alert = NSAlert()
        alert.messageText = "PreventSleep \(version)"
        alert.informativeText = """
        A tiny menu bar utility that keeps your Mac and display awake.

        github.com/nunoescu/PreventSleep
        """
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "GitHub")

        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertSecondButtonReturn,
           let url = URL(string: "https://github.com/nunoescu/PreventSleep") {
            NSWorkspace.shared.open(url)
        }
    }

    private func startIndefiniteSession() {
        invalidateTimers()
        deadline = nil

        if case .failure(let error) = sleepPreventer.start() {
            present(error: error)
        }
    }

    private func stopSession() {
        sleepPreventer.stop()
        invalidateTimers()
        deadline = nil
        updateMenu()
    }

    private func invalidateTimers() {
        stopTimer?.invalidate()
        stopTimer = nil
        countdownTimer?.invalidate()
        countdownTimer = nil
    }

    private func present(error: Error) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "PreventSleep could not complete the action"
        alert.informativeText = error.localizedDescription
        alert.addButton(withTitle: "OK")

        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    private func updateMenu() {
        let isPreventing = sleepPreventer.isPreventing

        if isPreventing, let deadline {
            statusTextItem.title = "Awake: \(CountdownFormatter.string(from: deadline.timeIntervalSinceNow))"
        } else {
            statusTextItem.title = isPreventing ? "Awake: ON" : "Awake: OFF"
        }

        toggleItem.state = isPreventing ? .on : .off
        loginItem.state = LoginItem.isEnabled ? .on : .off

        let symbolName = isPreventing ? "cup.and.saucer.fill" : "cup.and.saucer"
        statusItem.button?.image = NSImage(
            systemSymbolName: symbolName,
            accessibilityDescription: isPreventing ? "Keeping the Mac awake" : "Sleep allowed"
        )
    }
}
