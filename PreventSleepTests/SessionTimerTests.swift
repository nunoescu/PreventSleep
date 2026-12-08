import XCTest
@testable import PreventSleep

private final class FakeCancellable: SessionTimerCancellable {
    private(set) var isCancelled = false

    func cancel() {
        isCancelled = true
    }
}

private final class FakeScheduler {
    struct Event {
        let interval: TimeInterval
        let repeats: Bool
        let action: () -> Void
        let token: FakeCancellable
    }

    private(set) var events: [Event] = []

    func schedule(interval: TimeInterval, repeats: Bool, action: @escaping () -> Void) -> SessionTimerCancellable {
        let token = FakeCancellable()
        events.append(Event(interval: interval, repeats: repeats, action: action, token: token))
        return token
    }
}

final class SessionTimerTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000)
    private var scheduler: FakeScheduler!
    private var sut: SessionTimer!

    override func setUp() {
        super.setUp()
        scheduler = FakeScheduler()
        sut = SessionTimer(
            now: { self.now },
            scheduler: { interval, repeats, action in
                self.scheduler.schedule(interval: interval, repeats: repeats, action: action)
            }
        )
    }

    override func tearDown() {
        sut.stop()
        sut = nil
        scheduler = nil
        super.tearDown()
    }

    func testStartSetsDeadlineAndSchedulesExpirationAndCountdown() {
        sut.start(for: 15 * 60)

        XCTAssertEqual(sut.deadline, now.addingTimeInterval(15 * 60))
        XCTAssertTrue(sut.isActive)
        XCTAssertEqual(scheduler.events.count, 2)
        XCTAssertEqual(scheduler.events[0].interval, 15 * 60)
        XCTAssertFalse(scheduler.events[0].repeats)
        XCTAssertEqual(scheduler.events[1].interval, 1)
        XCTAssertTrue(scheduler.events[1].repeats)
    }

    func testCountdownTickInvokesCallback() {
        var ticks = 0
        sut.onTick = { ticks += 1 }
        sut.start(for: 30 * 60)

        scheduler.events[1].action()

        XCTAssertEqual(ticks, 1)
    }

    func testExpirationClearsSessionAndInvokesCallback() {
        var expirations = 0
        sut.onExpire = { expirations += 1 }
        sut.start(for: 60 * 60)

        scheduler.events[0].action()

        XCTAssertEqual(expirations, 1)
        XCTAssertNil(sut.deadline)
        XCTAssertFalse(sut.isActive)
        XCTAssertTrue(scheduler.events[0].token.isCancelled)
        XCTAssertTrue(scheduler.events[1].token.isCancelled)
    }

    func testExpirationOnlyFiresOnce() {
        var expirations = 0
        sut.onExpire = { expirations += 1 }
        sut.start(for: 15 * 60)

        scheduler.events[0].action()
        scheduler.events[0].action()

        XCTAssertEqual(expirations, 1)
    }

    func testStopCancelsTimersAndClearsDeadline() {
        sut.start(for: 2 * 60 * 60)
        let expiration = scheduler.events[0].token
        let ticker = scheduler.events[1].token

        sut.stop()

        XCTAssertNil(sut.deadline)
        XCTAssertFalse(sut.isActive)
        XCTAssertTrue(expiration.isCancelled)
        XCTAssertTrue(ticker.isCancelled)
    }

    func testStartingAgainCancelsPreviousSession() {
        sut.start(for: 15 * 60)
        let oldExpiration = scheduler.events[0].token
        let oldTicker = scheduler.events[1].token

        sut.start(for: 60 * 60)

        XCTAssertTrue(oldExpiration.isCancelled)
        XCTAssertTrue(oldTicker.isCancelled)
        XCTAssertEqual(sut.deadline, now.addingTimeInterval(60 * 60))
        XCTAssertEqual(scheduler.events.count, 4)
        XCTAssertEqual(scheduler.events[2].interval, 60 * 60)
    }
}
