import SwiftUI

extension View {
    /// Standard raised card.
    func cardSurface() -> some View {
        surface(AppColors.card, radius: AppRadius.card)
    }

    /// Nearly opaque panel that stays readable over satellite imagery.
    func mapSurface(radius: CGFloat = AppRadius.card) -> some View {
        surface(AppColors.background.opacity(0.88), radius: radius)
    }

    private func surface(_ color: Color, radius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background(color, in: shape)
            .overlay(shape.strokeBorder(AppColors.hairline, lineWidth: 1))
    }
}
