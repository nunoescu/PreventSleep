import Foundation
import IOKit.pwr_mgt
import os

/// Keeps the Mac awake by holding power-management assertions.
///
/// Two assertions are used: one prevents the system from idle-sleeping and the
/// other keeps the display on. Both are released when `stop()` is called.
final class SleepPreventer {
    enum StartError: LocalizedError {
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
    private let logger = Logger(subsystem: "com.preventsleep.app", category: "SleepPreventer")

    var isPreventing: Bool {
        systemAssertionID != 0 && displayAssertionID != 0
    }

    @discardableResult
    func start() -> Result<Void, StartError> {
        guard !isPreventing else { return .success(()) }

        var systemID: IOPMAssertionID = 0
        let systemResult = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "PreventSleep: keeping the system awake" as CFString,
            &systemID
        )
        guard systemResult == kIOReturnSuccess else {
            logger.error("Could not create the system assertion: \(systemResult)")
            return .failure(.systemAssertionFailed(systemResult))
        }
        systemAssertionID = systemID

        var displayID: IOPMAssertionID = 0
        let displayResult = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "PreventSleep: keeping the display awake" as CFString,
            &displayID
        )
        guard displayResult == kIOReturnSuccess else {
            logger.error("Could not create the display assertion: \(displayResult)")
            IOPMAssertionRelease(systemAssertionID)
            systemAssertionID = 0
            return .failure(.displayAssertionFailed(displayResult))
        }
        displayAssertionID = displayID

        logger.info("Sleep prevention enabled")
        return .success(())
    }

    func stop() {
        if systemAssertionID != 0 {
            IOPMAssertionRelease(systemAssertionID)
            systemAssertionID = 0
        }
        if displayAssertionID != 0 {
            IOPMAssertionRelease(displayAssertionID)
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
