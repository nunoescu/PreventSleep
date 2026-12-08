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
    private var statusItem: NSStatusItem!
    private let sleepPreventer = SleepPreventer()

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
        sleepPreventer.stop()
    }

    private func setupMenu() {
        let menu = NSMenu()

        statusTextItem.isEnabled = false
        menu.addItem(statusTextItem)
        menu.addItem(.separator())

        toggleItem.target = self
        menu.addItem(toggleItem)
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
        if case .failure(let error) = sleepPreventer.toggle() {
            present(error: error)
        }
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

        statusTextItem.title = isPreventing ? "Awake: ON" : "Awake: OFF"
        toggleItem.state = isPreventing ? .on : .off
        loginItem.state = LoginItem.isEnabled ? .on : .off

        let symbolName = isPreventing ? "cup.and.saucer.fill" : "cup.and.saucer"
        statusItem.button?.image = NSImage(
            systemSymbolName: symbolName,
            accessibilityDescription: isPreventing ? "Keeping the Mac awake" : "Sleep allowed"
        )
    }
}
