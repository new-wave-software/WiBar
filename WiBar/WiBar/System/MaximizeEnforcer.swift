import AppKit

/// Applies MaximizeGuard corrections after each tracker refresh: maximized
/// windows covering a permanently visible bar are shrunk so their bottom
/// edge sits on the bar's top. The ledger bounds retries so we stop fighting
/// apps that snap their size back.
@MainActor
final class MaximizeEnforcer {
    private var ledger: [UInt32: MaximizeGuard.Sent] = [:]
    /// windowID → the frame WiBar last put that window in, so a later bar
    /// geometry change can still recognize it (MaximizeGuard.corrections).
    /// Unlike the ledger this survives the window adopting the frame; entries
    /// go only when the window does.
    private var applied: [UInt32: CGRect] = [:]

    func enforce(windows: [TrackedWindow], barTops: [UInt32: CGFloat]) {
        guard !UserDefaults.standard.bool(forKey: MaximizeGuard.disabledStorageKey),
              !barTops.isEmpty else { return }
        let screens = NSScreen.screens.compactMap { screen in
            screen.displayID.map {
                ScreenInfo(id: $0, frame: screen.frame, visibleFrame: screen.visibleFrame)
            }
        }
        let live = Set(windows.map(\.id))
        applied = applied.filter { live.contains($0.key) }
        let corrections = MaximizeGuard.corrections(windows: windows, screens: screens,
                                                    barTops: barTops, applied: applied)
        let plan = MaximizeGuard.filter(corrections, windows: windows, ledger: ledger,
                                       now: ProcessInfo.processInfo.systemUptime)
        ledger = plan.ledger
        for correction in plan.send {
            // A refused write still counts as an attempt, one the app never
            // saw does not, and only a frame the app accepted marks the
            // window as ours.
            switch WindowActions.setFrame(correction.window, to: correction.frame) {
            case .applied: applied[correction.window.id] = correction.frame
            case .refused: break
            case .unreachable: ledger = MaximizeGuard.unreached(correction.window.id, ledger: ledger)
            }
        }
    }
}
