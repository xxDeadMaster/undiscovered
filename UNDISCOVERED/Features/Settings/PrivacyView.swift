import SwiftUI

struct PrivacyView: View {
    @State private var viewModel: PrivacyViewModel
    @State private var isConfirmingDeletion = false

    init(dependencies: AppDependencies) {
        _viewModel = State(initialValue: PrivacyViewModel(
            dataManagement: dependencies.dataManagement,
            discovery: dependencies.discovery.real,
            tracking: dependencies.tracking
        ))
    }

    var body: some View {
        SubscreenScaffold(
            title: "Privacy",
            errorMessage: viewModel.deletionResult == .failed
                ? "Your data couldn't be deleted. Nothing was changed."
                : nil
        ) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                fact("iphone", "Stored on this iPhone", "There is no account, and UNDISCOVERED has no server that receives your data.")
                fact("location", "Location only while open", "This version shows your position on the map. It doesn't save where you go.")
                fact("map", "Map images come from Apple", "Apple Maps downloads imagery for the area you view, so it needs a connection.")
            }

            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Button(role: .destructive) { isConfirmingDeletion = true } label: {
                    Text("Delete all exploration data")
                        .font(AppTypography.button)
                        .foregroundStyle(AppColors.destructive)
                        .frame(maxWidth: .infinity, minHeight: AppSize.button)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .cardSurface()
                .disabled(viewModel.isDeleting)

                Text(viewModel.deletionResult == .deleted
                    ? "Everything stored by UNDISCOVERED on this iPhone was deleted."
                    : "Removes discoveries, journeys, achievements, settings and your name.")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .confirmationDialog(
            "Delete all exploration data?",
            isPresented: $isConfirmingDeletion,
            titleVisibility: .visible
        ) {
            Button("Delete everything", role: .destructive) { Task { await viewModel.deleteAllData() } }
        } message: {
            Text("This can't be undone.")
        }
    }

    private func fact(_ symbolName: String, _ title: String, _ message: String) -> some View {
        HStack(alignment: .top, spacing: AppSpacing.md) {
            Image(systemName: symbolName)
                .foregroundStyle(AppColors.accent)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(title)
                    .font(AppTypography.cardTitle)
                    .foregroundStyle(AppColors.textPrimary)
                Text(message)
                    .font(AppTypography.label)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
