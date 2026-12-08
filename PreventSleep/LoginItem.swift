import ServiceManagement

/// Wraps `SMAppService` so the app can register itself as a login item.
enum LoginItem {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    static func toggle() throws {
        try setEnabled(!isEnabled)
    }
}
