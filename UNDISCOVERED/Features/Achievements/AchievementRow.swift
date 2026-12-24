import SwiftUI

struct AchievementRow: View {
    let item: AchievementProgress
    let progressText: String

    var body: some View {
        HStack(alignment: .top, spacing: AppSpacing.md) {
            badge
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(item.definition.title)
                    .font(AppTypography.cardTitle)
                    .foregroundStyle(AppColors.textPrimary)
                Text(item.definition.details)
                    .font(AppTypography.label)
                    .foregroundStyle(AppColors.textSecondary)
                status
                    .font(AppTypography.caption)
                    .padding(.top, AppSpacing.xxs)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(AppSpacing.md)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    private var badge: some View {
        Image(systemName: item.isUnlocked ? item.definition.symbolName : "lock.fill")
            .font(.system(.title3, weight: .medium))
            .foregroundStyle(item.isUnlocked ? AppColors.textOnAccent : AppColors.textSecondary)
            .frame(width: 56, height: 56)
            .background(item.isUnlocked ? AppColors.accent : AppColors.surface, in: Hexagon())
            .overlay(Hexagon().strokeBorder(AppColors.hairline, lineWidth: 1))
            .accessibilityLabel(item.isUnlocked ? "Unlocked" : "Locked")
    }

    @ViewBuilder
    private var status: some View {
        if let date = item.unlockedAt {
            Text("Unlocked \(date, format: .dateTime.day().month().year())")
                .foregroundStyle(AppColors.success)
        } else {
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                ProgressView(value: item.fraction)
                    .accessibilityHidden(true)
                Text(progressText)
                    .monospacedDigit()
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }
}
