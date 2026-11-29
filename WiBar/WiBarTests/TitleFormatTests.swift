import Testing
@testable import WiBar

struct TitleFormatTests {

    // MARK: titleOnly

    @Test func titleOnlyStripsEachSeparator() {
        for sep in [" - ", " – ", " — ", " | "] {
            #expect(TitleStyle.titleOnly.display(title: "report.pdf\(sep)Preview", appName: "Preview") == "report.pdf")
        }
    }

    @Test func titleOnlyLeavesUnsuffixedTitleAlone() {
        #expect(TitleStyle.titleOnly.display(title: "report.pdf", appName: "Preview") == "report.pdf")
    }

    @Test func titleOnlyDoesNotTouchInteriorDash() {
        #expect(TitleStyle.titleOnly.display(title: "foo - bar.txt", appName: "TextEdit") == "foo - bar.txt")
    }

    @Test func titleOnlyRequiresExactAppNameMatch() {
        // Suffix says "Google Chrome" but the app name is "Chrome" — no strip.
        #expect(TitleStyle.titleOnly.display(title: "Docs - Google Chrome", appName: "Chrome") == "Docs - Google Chrome")
    }

    @Test func titleOnlyStripsOnlyTheSuffixOccurrence() {
        #expect(TitleStyle.titleOnly.display(title: "Preview - notes - Preview", appName: "Preview") == "Preview - notes")
    }

    @Test func titleOnlyFallsBackWhenStrippingEmptiesTitle() {
        #expect(TitleStyle.titleOnly.display(title: " — Preview", appName: "Preview") == "Preview")
    }

    @Test func titleOnlyEmptyTitleFallsBackToAppName() {
        #expect(TitleStyle.titleOnly.display(title: "", appName: "Preview") == "Preview")
    }

    @Test func titleOnlyTitleEqualToAppNamePassesThrough() {
        #expect(TitleStyle.titleOnly.display(title: "Preview", appName: "Preview") == "Preview")
    }

    @Test func titleOnlyStripsAppNameFollowedByProfileSegment() {
        // Chrome appends the profile name after its own.
        #expect(TitleStyle.titleOnly.display(title: "Docs - Google Chrome – Work", appName: "Google Chrome") == "Docs – Work")
    }

    @Test func titleOnlyKeepsAppNameThatOnlyStartsASegment() {
        #expect(TitleStyle.titleOnly.display(title: "a - Preview notes", appName: "Preview") == "a - Preview notes")
    }

    @Test func titleOnlyIgnoresInvisibleCharacters() {
        // Edge puts a zero-width space inside its name.
        #expect(TitleStyle.titleOnly.display(title: "Docs - Microsoft\u{200B} Edge", appName: "Microsoft Edge") == "Docs")
        #expect(TitleStyle.titleOnly.display(title: "Docs\u{00A0}- Preview", appName: "Preview") == "Docs")
    }

    // MARK: rawTitle

    @Test func rawTitlePassesThroughUnchanged() {
        #expect(TitleStyle.rawTitle.display(title: "report.pdf — Preview", appName: "Preview") == "report.pdf — Preview")
    }

    @Test func rawTitleEmptyFallsBackToAppName() {
        #expect(TitleStyle.rawTitle.display(title: "", appName: "Preview") == "Preview")
    }

    // MARK: appAndTitle

    @Test func appAndTitleComposesWithEmDash() {
        #expect(TitleStyle.appAndTitle.display(title: "report.pdf", appName: "Preview") == "Preview — report.pdf")
    }

    @Test func appAndTitleStripsExistingSuffixFirst() {
        #expect(TitleStyle.appAndTitle.display(title: "Docs — Chrome", appName: "Chrome") == "Chrome — Docs")
    }

    @Test func appAndTitleCollapsesWhenTitleIsAppName() {
        #expect(TitleStyle.appAndTitle.display(title: "Preview", appName: "Preview") == "Preview")
    }

    @Test func appAndTitleCollapsesWhenTitleIsEmpty() {
        #expect(TitleStyle.appAndTitle.display(title: "", appName: "Preview") == "Preview")
    }

    // MARK: appOnly

    @Test func appOnlyIgnoresTitle() {
        #expect(TitleStyle.appOnly.display(title: "report.pdf — Preview", appName: "Preview") == "Preview")
    }

    // MARK: persistence contract

    @Test func rawValuesAreStable() {
        // Persisted in UserDefaults — renaming a case is a migration, not a refactor.
        #expect(TitleStyle.titleOnly.rawValue == "titleOnly")
        #expect(TitleStyle(rawValue: "nonsense") == nil)
        #expect(TitleStyle.storageKey == "titleStyle")
    }
}

struct TitleTruncationTests {

    @Test func rawValuesAreStable() {
        // Persisted in UserDefaults — renaming a case is a migration, not a refactor.
        #expect(TitleTruncation.middle.rawValue == "middle")
        #expect(TitleTruncation.end.rawValue == "end")
        #expect(TitleTruncation(rawValue: "nonsense") == nil)
        #expect(TitleTruncation.storageKey == "titleTruncation")
    }

    @Test func endIsTheDefault() {
        #expect(TitleTruncation.default == .end)
    }
}
