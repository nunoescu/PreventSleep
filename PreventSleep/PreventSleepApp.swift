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
    private let sessionTimer = SessionTimer()
    private let loginItemManager = LoginItem()

    private let statusTextItem = NSMenuItem(title: "Awake: OFF", action: nil, keyEquivalent: "")
    private lazy var toggleItem = NSMenuItem(
        title: "Keep Mac Awake",
        action: #selector(toggleSleep),
        keyEquivalent: "t"
    )
    private lazy var loginMenuItem = NSMenuItem(
        title: "Start at Login",
        action: #selector(toggleLoginItem),
        keyEquivalent: ""
    )

    override init() {
        super.init()
        sessionTimer.onTick = { [weak self] in
            self?.updateMenu()
        }
        sessionTimer.onExpire = { [weak self] in
            self?.stopSession()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.toolTip = "PreventSleep"

        setupMenu()
        updateMenu()
    }

    func applicationWillTerminate(_ notification: Notification) {
        sessionTimer.stop()
        sleepPreventer.stop()
    }

    private func setupMenu() {
        let menu = NSMenu()

        statusTextItem.isEnabled = false
        menu.addItem(statusTextItem)
        menu.addItem(.separator())

        toggleItem.target = self
        toggleItem.keyEquivalentModifierMask = [.command]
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

        loginMenuItem.target = self
        menu.addItem(loginMenuItem)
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

        sessionTimer.start(for: interval)
        updateMenu()
    }

    @objc private func toggleLoginItem() {
        do {
            try loginItemManager.toggle()
            if loginItemManager.needsApproval {
                presentApprovalMessage()
            }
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
        sessionTimer.stop()

        if case .failure(let error) = sleepPreventer.start() {
            present(error: error)
        }
    }

    private func stopSession() {
        sleepPreventer.stop()
        sessionTimer.stop()
        updateMenu()
    }

    private func present(error: Error) {
        present(message: error.localizedDescription)
    }

    private func presentApprovalMessage() {
        present(
            title: "Start at Login needs approval",
            message: "Open System Settings → General → Login Items and allow PreventSleep, then try again."
        )
    }

    private func present(title: String = "PreventSleep could not complete the action", message: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")

        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    private func updateMenu() {
        let isPreventing = sleepPreventer.isPreventing
        var remainingText: String?

        if isPreventing, let deadline = sessionTimer.deadline {
            let remaining = CountdownFormatter.string(from: deadline.timeIntervalSinceNow)
            remainingText = remaining
            statusTextItem.title = "Awake: \(remaining)"
        } else {
            statusTextItem.title = isPreventing ? "Awake: ON" : "Awake: OFF"
        }

        toggleItem.state = isPreventing ? .on : .off
        loginMenuItem.title = loginItemManager.needsApproval ? "Start at Login (Approval Needed)" : "Start at Login"
        loginMenuItem.state = loginItemManager.isEnabled ? .on : .off

        let stateDescription: String
        if let remainingText {
            stateDescription = "Awake, \(remainingText) remaining"
        } else {
            stateDescription = isPreventing ? "Awake" : "Sleep allowed"
        }

        statusItem.button?.toolTip = "PreventSleep — \(stateDescription)"
        statusItem.button?.setAccessibilityLabel("PreventSleep")
        statusItem.button?.setAccessibilityValue(stateDescription)
        statusItem.button?.setAccessibilityHelp("Keeps your Mac and display awake while enabled.")

        let symbolName = isPreventing ? "cup.and.saucer.fill" : "cup.and.saucer"
        statusItem.button?.image = NSImage(
            systemSymbolName: symbolName,
            accessibilityDescription: stateDescription
        )
    }
}
