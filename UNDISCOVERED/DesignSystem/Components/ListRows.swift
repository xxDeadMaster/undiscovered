import SwiftUI

struct NavigationRow: View {
    let title: String
    var detail: String?
    let symbolName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: symbolName)
                    .foregroundStyle(AppColors.accent)
                    .frame(width: 28)
                Text(title)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                if let detail {
                    Text(detail)
                        .font(AppTypography.label)
                        .foregroundStyle(AppColors.textSecondary)
                }
                Image(systemName: "chevron.right")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
            .font(AppTypography.body)
            .padding(.horizontal, AppSpacing.md)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("row-\(title.lowercased())")
    }
}

/// A label with a value on the right.
struct ValueRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title).foregroundStyle(AppColors.textPrimary)
            Spacer()
            Text(value)
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.trailing)
        }
        .font(AppTypography.body)
        .padding(.horizontal, AppSpacing.md)
        .frame(minHeight: 52)
        .accessibilityElement(children: .combine)
    }
}

struct RowDivider: View {
    var body: some View {
        Rectangle()
            .fill(AppColors.hairline)
            .frame(height: 1)
            .padding(.leading, AppSpacing.md)
    }
}
