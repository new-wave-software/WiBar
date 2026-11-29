import Foundation

/// Coalesces bursts of trigger() calls into one action call after `delay`.
/// nonisolated: callable from any context (AX callbacks, timers, tests).
nonisolated final class Debouncer: @unchecked Sendable {
    private let delay: TimeInterval
    private let queue: DispatchQueue
    private let action: @Sendable () -> Void
    private let lock = NSLock()
    private var pending: DispatchWorkItem?

    init(delay: TimeInterval, queue: DispatchQueue = .main, action: @escaping @Sendable () -> Void) {
        self.delay = delay
        self.queue = queue
        self.action = action
    }

    func trigger() {
        lock.withLock {
            pending?.cancel()
            let item = DispatchWorkItem(block: action)
            pending = item
            queue.asyncAfter(deadline: .now() + delay, execute: item)
        }
    }
}
