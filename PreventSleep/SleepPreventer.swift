import Foundation
import IOKit.pwr_mgt
import os

/// Abstraction over the IOKit power-assertion API.
///
/// The production implementation talks to IOKit. Tests inject a fake so failure
/// paths can be exercised without provoking real failures on the machine.
protocol PowerAssertionClient {
    func createAssertion(type: CFString, reason: String) -> (id: IOPMAssertionID, result: kern_return_t)
    func releaseAssertion(_ id: IOPMAssertionID)
}

struct IOKitPowerAssertionClient: PowerAssertionClient {
    func createAssertion(type: CFString, reason: String) -> (id: IOPMAssertionID, result: kern_return_t) {
        var id: IOPMAssertionID = 0
        let result = IOPMAssertionCreateWithName(
            type,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            reason as CFString,
            &id
        )
        return (id, result)
    }

    func releaseAssertion(_ id: IOPMAssertionID) {
        IOPMAssertionRelease(id)
    }
}

/// Keeps the Mac awake by holding power-management assertions.
///
/// Two assertions are used: one prevents the system from idle-sleeping and the
/// other keeps the display on. Both are released when `stop()` is called.
final class SleepPreventer {
    enum StartError: LocalizedError, Equatable {
        case systemAssertionFailed(kern_return_t)
        case displayAssertionFailed(kern_return_t)

        var errorDescription: String? {
            switch self {
            case .systemAssertionFailed(let code):
                return "Could not prevent the system from sleeping (error \(code))."
            case .displayAssertionFailed(let code):
                return "Could not keep the display awake (error \(code))."
            }
        }
    }

    private var systemAssertionID: IOPMAssertionID = 0
    private var displayAssertionID: IOPMAssertionID = 0
    private let client: PowerAssertionClient
    private let logger = Logger(subsystem: "com.preventsleep.app", category: "SleepPreventer")

    init(client: PowerAssertionClient = IOKitPowerAssertionClient()) {
        self.client = client
    }

    var isPreventing: Bool {
        systemAssertionID != 0 && displayAssertionID != 0
    }

    @discardableResult
    func start() -> Result<Void, StartError> {
        guard !isPreventing else { return .success(()) }

        let system = client.createAssertion(
            type: kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
            reason: "PreventSleep: keeping the system awake"
        )
        guard system.result == kIOReturnSuccess else {
            logger.error("Could not create the system assertion: \(system.result)")
            return .failure(.systemAssertionFailed(system.result))
        }
        systemAssertionID = system.id

        let display = client.createAssertion(
            type: kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            reason: "PreventSleep: keeping the display awake"
        )
        guard display.result == kIOReturnSuccess else {
            logger.error("Could not create the display assertion: \(display.result)")
            client.releaseAssertion(systemAssertionID)
            systemAssertionID = 0
            return .failure(.displayAssertionFailed(display.result))
        }
        displayAssertionID = display.id

        logger.info("Sleep prevention enabled")
        return .success(())
    }

    func stop() {
        if systemAssertionID != 0 {
            client.releaseAssertion(systemAssertionID)
            systemAssertionID = 0
        }
        if displayAssertionID != 0 {
            client.releaseAssertion(displayAssertionID)
            displayAssertionID = 0
        }
        logger.info("Sleep prevention disabled")
    }

    @discardableResult
    func toggle() -> Result<Void, StartError> {
        if isPreventing {
            stop()
            return .success(())
        }
        return start()
    }
}
