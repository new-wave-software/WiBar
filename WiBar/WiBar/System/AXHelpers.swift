import ApplicationServices
import CoreGraphics

/// The single allowed private API: maps an AX window element to its CGWindowID.
/// De-facto stable since 10.10; used by every macOS taskbar/window-manager app.
@_silgen_name("_AXUIElementGetWindow")
private func _AXUIElementGetWindow(_ element: AXUIElement, _ id: inout CGWindowID) -> AXError

/// Outcome of one AX request. `AXError` is not an `Error`, so this carries it
/// explicitly rather than through `Result`.
enum AXResult<Value> {
    case success(Value)
    case failure(AXError)

    var value: Value? {
        if case .success(let value) = self { return value }
        return nil
    }

    /// `.success` for a successful request, otherwise the AX error.
    var error: AXError {
        if case .failure(let error) = self { return error }
        return .success
    }

    /// `.cannotComplete` is what a hung app yields once the messaging timeout
    /// expires (and what a dying one yields at any time).
    var timedOut: Bool { error == .cannotComplete }

    func flatMap<T>(_ transform: (Value) -> AXResult<T>) -> AXResult<T> {
        switch self {
        case .success(let value): return transform(value)
        case .failure(let error): return .failure(error)
        }
    }
}

/// Reads across one app's AX tree, going quiet after the first timeout. AX is
/// synchronous IPC, so once an app has failed to answer within the messaging
/// timeout every further request to it would block for the same timeout
/// again; a hung app must cost one timeout per snapshot, not one per
/// attribute. Callers check `timedOut` to report the app to `AXCooldowns`.
struct AXReader {
    private(set) var timedOut = false

    /// The outcome to report for the whole read.
    var outcome: AXError { timedOut ? .cannotComplete : .success }

    mutating func value<T>(_ key: String, of element: AXUIElement) -> T? {
        take(element.read(key))
    }

    mutating func point(_ key: String, of element: AXUIElement) -> CGPoint? {
        take(element.readPoint(key))
    }

    mutating func size(_ key: String, of element: AXUIElement) -> CGSize? {
        take(element.readSize(key))
    }

    mutating func windowID(of element: AXUIElement) -> UInt32? {
        take(element.readWindowID())
    }

    private mutating func take<T>(_ request: @autoclosure () -> AXResult<T>) -> T? {
        guard !timedOut else { return nil }
        let result = request()
        if result.timedOut { timedOut = true }
        return result.value
    }
}

extension AXUIElement {
    /// Longest any single AX request may block the main actor. Without a bound
    /// one unresponsive app stalls every bar, menu and setting for as long as
    /// it stays hung.
    static let messagingTimeout: Float = 0.25

    /// Application element, already bounded by `messagingTimeout`.
    ///
    /// The SDK applies a timeout only to the exact element it was set on, not
    /// to the windows, children or buttons reached through it, so every
    /// element handed out by the readers below is bounded the same way.
    /// Nothing outside this file should create or receive an unbounded element.
    static func application(pid: pid_t) -> AXUIElement {
        let element = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(element, messagingTimeout)
        return element
    }

    /// Typed attribute read. Elements in the value inherit the messaging
    /// timeout. A value of another type than requested reads as `.noValue`.
    func read<T>(_ key: String) -> AXResult<T> {
        var raw: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(self, key as CFString, &raw)
        guard error == .success, let raw else { return .failure(error == .success ? .noValue : error) }
        Self.bound(raw)
        guard let value = raw as? T else { return .failure(.noValue) }
        return .success(value)
    }

    /// Typed attribute read that treats every failure as "absent".
    func attribute<T>(_ key: String) -> T? {
        (read(key) as AXResult<T>).value
    }

    /// `AXValue`-wrapped attributes are decoded by concrete type: `AXValueGetValue`
    /// writes through a raw pointer, so the destination must be exactly the
    /// struct the `AXValueType` describes.
    func readPoint(_ key: String) -> AXResult<CGPoint> {
        axValue(key).flatMap { raw in
            var result = CGPoint.zero
            return AXValueGetValue(raw, .cgPoint, &result) ? .success(result) : .failure(.noValue)
        }
    }

    func readSize(_ key: String) -> AXResult<CGSize> {
        axValue(key).flatMap { raw in
            var result = CGSize.zero
            return AXValueGetValue(raw, .cgSize, &result) ? .success(result) : .failure(.noValue)
        }
    }

    func point(_ key: String) -> CGPoint? { readPoint(key).value }

    func size(_ key: String) -> CGSize? { readSize(key).value }

    private func axValue(_ key: String) -> AXResult<AXValue> {
        (read(key) as AXResult<CFTypeRef>).flatMap { raw in
            CFGetTypeID(raw) == AXValueGetTypeID() ? .success(raw as! AXValue) : .failure(.noValue)
        }
    }

    /// Writes one attribute; the error is the app's answer (or its silence).
    func set(_ key: String, to value: CFTypeRef) -> AXError {
        AXUIElementSetAttributeValue(self, key as CFString, value)
    }

    func set(_ key: String, to point: CGPoint) -> AXError {
        var point = point
        guard let value = AXValueCreate(.cgPoint, &point) else { return .illegalArgument }
        return set(key, to: value)
    }

    func set(_ key: String, to size: CGSize) -> AXError {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return .illegalArgument }
        return set(key, to: value)
    }

    func perform(_ action: String) -> AXError {
        AXUIElementPerformAction(self, action as CFString)
    }

    /// The window's CGWindowID; a request to the owning app like any other.
    func readWindowID() -> AXResult<UInt32> {
        var id: CGWindowID = 0
        let error = _AXUIElementGetWindow(self, &id)
        guard error == .success else { return .failure(error) }
        return id == kCGNullWindowID ? .failure(.noValue) : .success(id)
    }

    var windowID: UInt32? { readWindowID().value }

    /// AXWindows of an application element; empty for broken/absent AX trees.
    var windowElements: [AXUIElement] {
        windowElementsResult().value ?? []
    }

    /// AXWindows, keeping the AX error. An empty success means "this app really
    /// has no windows"; a failure means "we could not ask" — the two must not be
    /// confused by anything that acts on windowless apps.
    func windowElementsResult() -> AXResult<[AXUIElement]> {
        (read(kAXWindowsAttribute) as AXResult<CFTypeRef>)
            .flatMap { .success($0 as? [AXUIElement] ?? []) }
    }

    /// Applies the messaging timeout to the element(s) inside a freshly read value.
    private static func bound(_ raw: CFTypeRef) {
        if CFGetTypeID(raw) == AXUIElementGetTypeID() {
            AXUIElementSetMessagingTimeout(raw as! AXUIElement, messagingTimeout)
        } else if CFGetTypeID(raw) == CFArrayGetTypeID() {
            for item in (raw as! CFArray) as [AnyObject] where CFGetTypeID(item) == AXUIElementGetTypeID() {
                AXUIElementSetMessagingTimeout(item as! AXUIElement, messagingTimeout)
            }
        }
    }
}
