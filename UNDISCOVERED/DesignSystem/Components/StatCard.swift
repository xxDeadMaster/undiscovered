import SwiftUI

struct StatCard: View {
    let title: String
    let value: String
    let symbolName: String

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Image(systemName: symbolName)
                .foregroundStyle(AppColors.accent)
                // Symbols differ in height; a fixed row keeps neighboring cards equal.
                .frame(height: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(value)
                    .font(AppTypography.statNumber)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(title)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.md)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }
}

/// Two-column grid of stat cards.
struct StatGrid: View {
    struct Item: Identifiable {
        let title: String
        let value: String
        let symbolName: String
        var id: String { title }
    }

    let items: [Item]

    private let columns = [
        GridItem(.flexible(), spacing: AppSpacing.sm),
        GridItem(.flexible(), spacing: AppSpacing.sm),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: AppSpacing.sm) {
            ForEach(items) { item in
                StatCard(title: item.title, value: item.value, symbolName: item.symbolName)
            }
        }
    }
}
