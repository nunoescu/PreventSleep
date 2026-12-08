import XCTest
import ServiceManagement
@testable import PreventSleep

private final class FakeLoginItemService: LoginItemService {
    var status: SMAppService.Status = .notRegistered
    var registerError: Error?
    var unregisterError: Error?
    private(set) var registerCalls = 0
    private(set) var unregisterCalls = 0

    func register() throws {
        registerCalls += 1
        if let registerError {
            throw registerError
        }
        status = .enabled
    }

    func unregister() throws {
        unregisterCalls += 1
        if let unregisterError {
            throw unregisterError
        }
        status = .notRegistered
    }
}

private struct FakeLoginItemError: Error {}

final class LoginItemTests: XCTestCase {
    private var service: FakeLoginItemService!
    private var sut: LoginItem!

    override func setUp() {
        super.setUp()
        service = FakeLoginItemService()
        sut = LoginItem(service: service)
    }

    override func tearDown() {
        sut = nil
        service = nil
        super.tearDown()
    }

    func testEnabledStateReflectsServiceStatus() {
        XCTAssertFalse(sut.isEnabled)

        service.status = .enabled
        XCTAssertTrue(sut.isEnabled)
        XCTAssertEqual(sut.state, .enabled)
    }

    func testRequiresApprovalIsReported() {
        service.status = .requiresApproval

        XCTAssertTrue(sut.needsApproval)
        XCTAssertFalse(sut.isEnabled)
        XCTAssertEqual(sut.state, .requiresApproval)
    }

    func testToggleRegistersWhenDisabled() throws {
        try sut.toggle()

        XCTAssertEqual(service.registerCalls, 1)
        XCTAssertEqual(service.unregisterCalls, 0)
        XCTAssertTrue(sut.isEnabled)
    }

    func testToggleUnregistersWhenEnabled() throws {
        service.status = .enabled

        try sut.toggle()

        XCTAssertEqual(service.unregisterCalls, 1)
        XCTAssertEqual(service.registerCalls, 0)
        XCTAssertFalse(sut.isEnabled)
    }

    func testRegisterFailurePropagates() {
        service.registerError = FakeLoginItemError()

        XCTAssertThrowsError(try sut.setEnabled(true)) { error in
            XCTAssertTrue(error is FakeLoginItemError)
        }
        XCTAssertEqual(service.registerCalls, 1)
        XCTAssertFalse(sut.isEnabled)
    }
}
