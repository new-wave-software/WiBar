import Foundation
import Testing
@testable import WiBar

struct PinnedAppsTests {
    private let a = "/Applications/Alpha.app"
    private let b = "/Applications/Bravo.app"
    private let c = "/Applications/Charlie.app"

    @Test func togglingAbsentPathAppendsIt() {
        #expect(PinnedApps.toggling(c, in: [a, b]) == [a, b, c])
    }

    @Test func togglingPresentPathRemovesIt() {
        #expect(PinnedApps.toggling(b, in: [a, b, c]) == [a, c])
    }

    @Test func removalPreservesOrderOfRemaining() {
        #expect(PinnedApps.toggling(a, in: [c, a, b]) == [c, b])
    }

    @Test func togglingTwiceRestoresTheOriginalList() {
        let once = PinnedApps.toggling(c, in: [a, b])
        #expect(PinnedApps.toggling(c, in: once) == [a, b])
    }

    @Test func togglingIntoEmptyListPinsIt() {
        #expect(PinnedApps.toggling(a, in: []) == [a])
    }

    @Test func resolveSkipsMissingBundlesButKeepsOrder() {
        let paths = ["/Apps/A.app", "/Volumes/Gone/B.app", "/Apps/C.app"]
        let resolved = PinnedApps.resolve(
            paths: paths,
            exists: { !$0.hasPrefix("/Volumes/Gone") },
            displayName: { ($0 as NSString).lastPathComponent })
        #expect(resolved.map(\.name) == ["A.app", "C.app"])
        #expect(resolved.map(\.url.path) == ["/Apps/A.app", "/Apps/C.app"])
    }

    @Test func resolveReturnsEmptyForNoPaths() {
        #expect(PinnedApps.resolve(paths: [], exists: { _ in true },
                                   displayName: { $0 }).isEmpty)
    }

    @Test func resolveReturnsEmptyWhenNothingExists() {
        #expect(PinnedApps.resolve(paths: ["/Apps/A.app"], exists: { _ in false },
                                   displayName: { $0 }).isEmpty)
    }
}
