import SwiftUI

enum AppSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
}

enum AppRadius {
    static let control: CGFloat = 12
    static let card: CGFloat = 16
}

enum AppSize {
    /// Apple's minimum comfortable touch target.
    static let touchTarget: CGFloat = 44
    static let button: CGFloat = 50
}

enum AppMotion {
    static let standard = Animation.easeInOut(duration: 0.22)
}
