import SwiftUI

/// Text styles built on Dynamic Type, so every size follows the user's text setting.
enum AppTypography {
    static let screenTitle = Font.system(.largeTitle, design: .default, weight: .bold)
    static let heroNumber = Font.system(.largeTitle, design: .default, weight: .light).monospacedDigit()
    static let statNumber = Font.system(.title2, design: .default, weight: .medium).monospacedDigit()
    static let compactNumber = Font.system(.headline, design: .default, weight: .semibold).monospacedDigit()
    static let sectionTitle = Font.system(.title3, design: .default, weight: .semibold)
    static let cardTitle = Font.system(.headline, design: .default, weight: .semibold)
    static let body = Font.system(.body)
    static let button = Font.system(.body, design: .default, weight: .semibold)
    static let label = Font.system(.subheadline)
    static let caption = Font.system(.footnote)
    static let tabLabel = Font.system(.caption2, design: .default, weight: .medium)
}
