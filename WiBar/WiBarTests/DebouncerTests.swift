import Testing
import Foundation
@testable import WiBar

private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var _value = 0
    var value: Int { lock.withLock { _value } }
    func increment() { lock.withLock { _value += 1 } }
}

struct DebouncerTests {
    @Test func burstOfTriggersFiresOnce() async throws {
        let counter = Counter()
        let debouncer = Debouncer(delay: 0.05, queue: .global()) { counter.increment() }
        for _ in 0..<10 { debouncer.trigger() }
        try await Task.sleep(for: .milliseconds(300))
        #expect(counter.value == 1)
    }

    @Test func separatedTriggersFireSeparately() async throws {
        let counter = Counter()
        let debouncer = Debouncer(delay: 0.05, queue: .global()) { counter.increment() }
        debouncer.trigger()
        try await Task.sleep(for: .milliseconds(200))
        debouncer.trigger()
        try await Task.sleep(for: .milliseconds(200))
        #expect(counter.value == 2)
    }
}
