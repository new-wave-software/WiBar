import Testing
import Foundation
import CoreGraphics
@testable import WiBar

struct GeometryHelpersTests {
    @Test func flipConvertsTopLeftToBottomLeftOrigin() {
        // Primary screen 1000 pt tall. A CG rect at top-left y=100, height 200
        // has its Cocoa origin at 1000 - 100 - 200 = 700.
        let cg = CGRect(x: 50, y: 100, width: 300, height: 200)
        let cocoa = cg.flippedToCocoa(primaryScreenHeight: 1000)
        #expect(cocoa == CGRect(x: 50, y: 700, width: 300, height: 200))
    }

    @Test func flipIsItsOwnInverse() {
        let r = CGRect(x: -1440, y: 200, width: 800, height: 600)
        #expect(r.flippedToCocoa(primaryScreenHeight: 900)
                 .flippedToCocoa(primaryScreenHeight: 900) == r)
    }

    @Test func areaOfNullRectIsZero() {
        #expect(CGRect.null.area == 0)
        #expect(CGRect(x: 0, y: 0, width: 10, height: 5).area == 50)
    }

    @Test func approximateEquality() {
        let a = CGRect(x: 0, y: 0, width: 100, height: 100)
        let b = CGRect(x: 1, y: -1, width: 101, height: 99)
        #expect(a.approximatelyEquals(b, tolerance: 2))
        #expect(!a.approximatelyEquals(b, tolerance: 0.5))
    }

    @Test func nonEmptyString() {
        #expect("hi".nonEmpty == "hi")
        #expect("".nonEmpty == nil)
    }
}

/// `isUsableWindowFrame` — the gate every AX frame write goes through.
struct UsableWindowFrameTests {
    @Test func ordinaryFrameIsUsable() {
        #expect(CGRect(x: 10, y: 20, width: 400, height: 300).isUsableWindowFrame)
    }

    @Test func nullIsNotUsable() {
        #expect(!CGRect.null.isUsableWindowFrame)
    }

    @Test func infiniteIsNotUsable() {
        #expect(!CGRect.infinite.isUsableWindowFrame)
    }

    @Test func zeroSizeIsNotUsable() {
        #expect(!CGRect.zero.isUsableWindowFrame)
        #expect(!CGRect(x: 10, y: 10, width: 400, height: 0).isUsableWindowFrame)
    }

    @Test func negativeSizeIsNotUsable() {
        #expect(!CGRect(x: 10, y: 10, width: -400, height: 300).isUsableWindowFrame)
    }

    @Test func nonFiniteValuesAreNotUsable() {
        #expect(!CGRect(x: CGFloat.nan, y: 10, width: 400, height: 300).isUsableWindowFrame)
        #expect(!CGRect(x: 10, y: 10, width: CGFloat.infinity, height: 300).isUsableWindowFrame)
    }
}
