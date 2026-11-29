import Foundation

/// How a raw Dock badge label renders on a tab icon.
enum BadgeIndicator: Equatable, Sendable {
    case count(String)  // "4", "99+"
    case dot            // non-numeric label, e.g. "•"
}

enum BadgeFormat {
    /// nil for empty/whitespace labels; .count for numeric labels (capped at
    /// "99+"); .dot for anything else, including digit strings too long for Int.
    static func indicator(for label: String) -> BadgeIndicator? {
        let trimmed = label.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        let digits = trimmed.filter(\.isWholeNumber)
        let isNumeric = !digits.isEmpty
            && trimmed.allSatisfy { $0.isWholeNumber || ",. ".contains($0) }
        guard isNumeric, let n = Int(digits) else { return .dot }
        return .count(n > 99 ? "99+" : String(n))
    }
}
