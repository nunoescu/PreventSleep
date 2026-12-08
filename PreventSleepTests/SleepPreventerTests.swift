import XCTest
import IOKit.pwr_mgt
@testable import PreventSleep

private final class FakePowerAssertionClient: PowerAssertionClient {
    struct Call {
        let type: CFString
        let reason: String
    }

    var results: [(IOPMAssertionID, kern_return_t)] = []
    private(set) var calls: [Call] = []
    private(set) var released: [IOPMAssertionID] = []
    private var nextID: IOPMAssertionID = 1

    func createAssertion(type: CFString, reason: String) -> (id: IOPMAssertionID, result: kern_return_t) {
        calls.append(Call(type: type, reason: reason))

        if results.isEmpty {
            let id = nextID
            nextID += 1
            return (id: id, result: kIOReturnSuccess)
        }

        let result = results.removeFirst()
        return (id: result.0, result: result.1)
    }

    func releaseAssertion(_ id: IOPMAssertionID) {
        released.append(id)
    }
}

final class SleepPreventerTests: XCTestCase {
    private var client: FakePowerAssertionClient!
    private var sut: SleepPreventer!

    override func setUp() {
        super.setUp()
        client = FakePowerAssertionClient()
        sut = SleepPreventer(client: client)
    }

    override func tearDown() {
        sut.stop()
        sut = nil
        client = nil
        super.tearDown()
    }

    func testStartsPreventingAndCreatesBothAssertions() throws {
        XCTAssertFalse(sut.isPreventing)

        try sut.start().get()

        XCTAssertTrue(sut.isPreventing)
        XCTAssertEqual(client.calls.count, 2)
    }

    func testSystemAssertionFailureDoesNotCreateDisplayAssertion() {
        client.results = [(0, kIOReturnError)]

        XCTAssertThrowsError(try sut.start().get()) { error in
            XCTAssertEqual(error as? SleepPreventer.StartError, .systemAssertionFailed(kIOReturnError))
        }
        XCTAssertFalse(sut.isPreventing)
        XCTAssertEqual(client.calls.count, 1)
        XCTAssertTrue(client.released.isEmpty)
    }

    func testDisplayAssertionFailureReleasesSystemAssertion() {
        client.results = [(42, kIOReturnSuccess), (0, kIOReturnError)]

        XCTAssertThrowsError(try sut.start().get()) { error in
            XCTAssertEqual(error as? SleepPreventer.StartError, .displayAssertionFailed(kIOReturnError))
        }
        XCTAssertFalse(sut.isPreventing)
        XCTAssertEqual(client.released, [42])
    }

    func testRetryAfterDisplayFailureCanSucceed() throws {
        client.results = [(42, kIOReturnSuccess), (0, kIOReturnError)]
        XCTAssertThrowsError(try sut.start().get())
        XCTAssertFalse(sut.isPreventing)

        try sut.start().get()

        XCTAssertTrue(sut.isPreventing)
        XCTAssertEqual(client.released, [42])
    }

    func testStopReleasesBothAssertions() throws {
        try sut.start().get()

        sut.stop()

        XCTAssertFalse(sut.isPreventing)
        XCTAssertEqual(Set(client.released), Set([1, 2]))
    }

    func testStartingTwiceIsIdempotent() throws {
        try sut.start().get()
        try sut.start().get()

        XCTAssertTrue(sut.isPreventing)
        XCTAssertEqual(client.calls.count, 2)
    }

    func testStoppingTwiceIsSafe() throws {
        try sut.start().get()
        sut.stop()
        sut.stop()

        XCTAssertFalse(sut.isPreventing)
        XCTAssertEqual(client.released.count, 2)
    }

    func testToggleStartsAndStops() throws {
        try sut.toggle().get()
        XCTAssertTrue(sut.isPreventing)

        try sut.toggle().get()
        XCTAssertFalse(sut.isPreventing)
    }
}
