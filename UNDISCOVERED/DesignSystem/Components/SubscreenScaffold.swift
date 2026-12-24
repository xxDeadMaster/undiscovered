import SwiftUI

/// Layout for screens pushed onto a navigation stack, with the system back button.
struct SubscreenScaffold<Content: View>: View {
    let title: String
    var errorMessage: String?
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                if let errorMessage { InlineErrorView(message: errorMessage) }
                content
            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.background)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(AppColors.background, for: .navigationBar)
    }
}
