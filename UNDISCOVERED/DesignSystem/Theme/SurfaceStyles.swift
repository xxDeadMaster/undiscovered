import SwiftUI

extension View {
    /// Standard raised card.
    func cardSurface() -> some View {
        surface(AppColors.card, in: Self.shape(AppRadius.card))
    }

    /// Dark glass over the map. The blur dissolves map labels so they cannot clash with the text.
    func mapSurface(radius: CGFloat = AppRadius.card) -> some View {
        surface(AppColors.background.opacity(0.8), in: Self.shape(radius))
            .background(.regularMaterial, in: Self.shape(radius))
    }

    private static func shape(_ radius: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }

    private func surface(_ color: Color, in shape: RoundedRectangle) -> some View {
        background(color, in: shape)
            .overlay(shape.strokeBorder(AppColors.hairline, lineWidth: 1))
    }
}
