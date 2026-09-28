import IOKit.pwr_mgt

class SleepPreventer {
    private var systemAssertionID: IOPMAssertionID = 0
    private var displayAssertionID: IOPMAssertionID = 0

    var isPreventing: Bool {
        return systemAssertionID != 0
    }

    func toggle() {
        if isPreventing {
            stop()
        } else {
            start()
        }
    }

    func start() {
        var sysID: IOPMAssertionID = 0
        IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "PreventSleep: keeping system awake" as CFString,
            &sysID
        )
        systemAssertionID = sysID

        var dispID: IOPMAssertionID = 0
        IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "PreventSleep: keeping display awake" as CFString,
            &dispID
        )
        displayAssertionID = dispID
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
    }
}
