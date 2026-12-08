import ServiceManagement

/// Injectable wrapper around `SMAppService` so login-item behaviour can be tested.
protocol LoginItemService {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
}

struct SystemLoginItemService: LoginItemService {
    var status: SMAppService.Status {
        SMAppService.mainApp.status
    }

    func register() throws {
        try SMAppService.mainApp.register()
    }

    func unregister() throws {
        try SMAppService.mainApp.unregister()
    }
}

/// Small controller around the app's login-item registration.
final class LoginItem {
    enum State: Equatable {
        case enabled
        case disabled
        case requiresApproval
    }

    private let service: LoginItemService

    init(service: LoginItemService = SystemLoginItemService()) {
        self.service = service
    }

    var state: State {
        switch service.status {
        case .enabled:
            return .enabled
        case .requiresApproval:
            return .requiresApproval
        default:
            return .disabled
        }
    }

    var isEnabled: Bool {
        state == .enabled
    }

    var needsApproval: Bool {
        state == .requiresApproval
    }

    func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try service.register()
        } else {
            try service.unregister()
        }
    }

    func toggle() throws {
        try setEnabled(!isEnabled)
    }
}
