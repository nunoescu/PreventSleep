import SwiftUI

@main
struct PreventSleepApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var sleepPreventer = SleepPreventer()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "cup.and.saucer", accessibilityDescription: "PreventSleep")
            button.image?.isTemplate = false
        }

        setupMenu()
    }

    private func setupMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Awake: OFF", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())

        let toggleItem = NSMenuItem(title: "Prevent Sleep", action: #selector(toggleSleep), keyEquivalent: "")
        toggleItem.target = self
        toggleItem.state = .off
        menu.addItem(toggleItem)

        menu.addItem(NSMenuItem.separator())

        let loginItem = NSMenuItem(title: "Start at Login", action: #selector(toggleLoginItem), keyEquivalent: "")
        loginItem.target = self
        loginItem.state = LoginItem.isEnabled ? .on : .off
        menu.addItem(loginItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func toggleSleep() {
        sleepPreventer.toggle()
        updateMenu()
    }

    @objc private func toggleLoginItem() {
        LoginItem.toggle()
        updateMenu()
    }

    private func updateMenu() {
        guard let menu = statusItem.menu else { return }

        let isPreventing = sleepPreventer.isPreventing
        menu.item(at: 0)?.title = isPreventing ? "Awake: ON" : "Awake: OFF"
        menu.item(at: 2)?.state = isPreventing ? .on : .off
        menu.item(at: 4)?.state = LoginItem.isEnabled ? .on : .off

        if let button = statusItem.button {
            let symbolName = isPreventing ? "cup.and.saucer.fill" : "cup.and.saucer"
            button.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "PreventSleep")
        }
    }
}
