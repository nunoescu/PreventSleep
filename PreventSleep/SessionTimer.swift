import Foundation

/// Cancels a scheduled timer. Kept small so tests can provide their own scheduler.
protocol SessionTimerCancellable {
    func cancel()
}

/// Owns the countdown and automatic stop of a timed awake session.
///
/// The current date and the timer scheduler are injectable, which keeps the
/// lifecycle logic testable without sleeping for real minutes.
final class SessionTimer {
    typealias Now = () -> Date
    typealias Scheduler = (_ interval: TimeInterval, _ repeats: Bool, _ action: @escaping () -> Void) -> SessionTimerCancellable

    private let now: Now
    private let scheduler: Scheduler
    private var expiration: SessionTimerCancellable?
    private var ticker: SessionTimerCancellable?

    private(set) var deadline: Date?
    var onTick: (() -> Void)?
    var onExpire: (() -> Void)?

    init(now: @escaping Now = Date.init,
         scheduler: @escaping Scheduler = SessionTimer.mainRunLoopScheduler) {
        self.now = now
        self.scheduler = scheduler
    }

    var isActive: Bool {
        deadline != nil
    }

    func start(for duration: TimeInterval) {
        stop()
        deadline = now().addingTimeInterval(duration)

        expiration = scheduler(duration, false) { [weak self] in
            self?.expire()
        }
        ticker = scheduler(1, true) { [weak self] in
            self?.onTick?()
        }
    }

    func stop() {
        expiration?.cancel()
        ticker?.cancel()
        expiration = nil
        ticker = nil
        deadline = nil
    }

    private func expire() {
        guard deadline != nil else { return }
        stop()
        onExpire?()
    }

    private static func mainRunLoopScheduler(
        interval: TimeInterval,
        repeats: Bool,
        action: @escaping () -> Void
    ) -> SessionTimerCancellable {
        let timer = Timer(timeInterval: interval, repeats: repeats) { _ in
            action()
        }
        RunLoop.main.add(timer, forMode: .common)
        return TimerCancellable(timer: timer)
    }
}

private final class TimerCancellable: SessionTimerCancellable {
    private var timer: Timer?

    init(timer: Timer) {
        self.timer = timer
    }

    func cancel() {
        timer?.invalidate()
        timer = nil
    }
}
