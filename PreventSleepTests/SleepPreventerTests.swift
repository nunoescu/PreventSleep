import XCTest
@testable import PreventSleep

final class SleepPreventerTests: XCTestCase {
    private var sut: SleepPreventer!

    override func setUp() {
        super.setUp()
        sut = SleepPreventer()
    }

    override func tearDown() {
        sut.stop()
        sut = nil
        super.tearDown()
    }

    func testStartsPreventing() throws {
        XCTAssertFalse(sut.isPreventing)

        try sut.start().get()

        XCTAssertTrue(sut.isPreventing)
    }

    func testStopReleasesAssertions() throws {
        try sut.start().get()
        XCTAssertTrue(sut.isPreventing)

        sut.stop()

        XCTAssertFalse(sut.isPreventing)
    }

    func testStartingTwiceIsIdempotent() throws {
        try sut.start().get()
        try sut.start().get()

        XCTAssertTrue(sut.isPreventing)
    }

    func testStoppingTwiceIsSafe() throws {
        try sut.start().get()
        sut.stop()
        sut.stop()

        XCTAssertFalse(sut.isPreventing)
    }

    func testToggleStartsAndStops() throws {
        try sut.toggle().get()
        XCTAssertTrue(sut.isPreventing)

        try sut.toggle().get()
        XCTAssertFalse(sut.isPreventing)
    }
}
