import SwiftUI

struct EmptyStateView: View {
    let title: String
    let message: String
    let symbolName: String

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            ZStack {
                HexField()
                    .frame(height: 150)
                Image(systemName: symbolName)
                    .font(.title)
                    .foregroundStyle(AppColors.accent)
                    .frame(width: 68, height: 68)
                    .background(AppColors.surface, in: Hexagon())
                    .overlay(Hexagon().strokeBorder(AppColors.accent.opacity(0.6), lineWidth: 1))
                    .accessibilityHidden(true)
            }
            VStack(spacing: AppSpacing.xs) {
                Text(title)
                    .font(AppTypography.cardTitle)
                    .foregroundStyle(AppColors.textPrimary)
                Text(message)
                    .font(AppTypography.label)
                    .foregroundStyle(AppColors.textSecondary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, AppSpacing.lg)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, AppSpacing.lg)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
