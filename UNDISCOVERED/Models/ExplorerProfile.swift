import Foundation

/// The on-device explorer identity. No account is involved.
struct ExplorerProfile: Equatable, Sendable {
    static let defaultName = "Explorer"
    static let maximumNameLength = 30

    var name: String
    let createdAt: Date

    /// Trims and limits a user-entered name. Returns nil when nothing usable remains.
    static func sanitizedName(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(maximumNameLength))
    }

    var initials: String {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first)
        return String(letters).uppercased()
    }
}
