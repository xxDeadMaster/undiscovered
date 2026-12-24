import SwiftUI

/// The only place color values are written. Views refer to roles, never to hex values.
enum AppColors {
    static let background = Color(hex: 0x090B0F)
    static let surface = Color(hex: 0x12161D)
    static let card = Color(hex: 0x191F28)
    /// Deep charcoal over undiscovered ground.
    static let fog = Color(hex: 0x0C1015)
    static let hairline = Color(hex: 0xF5F7FA).opacity(0.08)

    static let textPrimary = Color(hex: 0xF5F7FA)
    static let textSecondary = Color(hex: 0x8993A2)
    static let textOnAccent = Color(hex: 0x090B0F)

    static let accent = Color(hex: 0x50B8FF)
    static let success = Color(hex: 0x49D69B)
    static let warning = Color(hex: 0xE8B45A)
    static let destructive = Color(hex: 0xFF6B6B)
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
