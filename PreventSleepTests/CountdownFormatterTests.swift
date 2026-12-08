import XCTest
@testable import PreventSleep

final class CountdownFormatterTests: XCTestCase {
    func testZero() {
        XCTAssertEqual(CountdownFormatter.string(from: 0), "0:00")
    }

    func testRoundsPartialSecondsUp() {
        XCTAssertEqual(CountdownFormatter.string(from: 0.1), "0:01")
        XCTAssertEqual(CountdownFormatter.string(from: 59.2), "1:00")
    }

    func testMinutesAndSeconds() {
        XCTAssertEqual(CountdownFormatter.string(from: 59), "0:59")
        XCTAssertEqual(CountdownFormatter.string(from: 60), "1:00")
        XCTAssertEqual(CountdownFormatter.string(from: 3599), "59:59")
    }

    func testHours() {
        XCTAssertEqual(CountdownFormatter.string(from: 3600), "1:00:00")
        XCTAssertEqual(CountdownFormatter.string(from: 3661), "1:01:01")
        XCTAssertEqual(CountdownFormatter.string(from: 7325), "2:02:05")
    }

    func testNegativeValuesClampToZero() {
        XCTAssertEqual(CountdownFormatter.string(from: -10), "0:00")
    }
}
