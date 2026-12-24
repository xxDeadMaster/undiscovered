import SwiftUI

/// Shared layout for the scrolling tabs: title, content, and an error message when loading fails.
struct ScreenScaffold<Content: View>: View {
    let title: String
    var errorMessage: String?
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                Text(title)
                    .font(AppTypography.screenTitle)
                    .foregroundStyle(AppColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let errorMessage { InlineErrorView(message: errorMessage) }
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, AppSpacing.md)
            .padding(.top, AppSpacing.md)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColors.background)
    }
}

struct InlineErrorView: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(AppTypography.label)
            .foregroundStyle(AppColors.warning)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.md)
            .cardSurface()
    }
}
