import SwiftUI

struct ProfileView: View {
    let isSelected: Bool
    private let dependencies: AppDependencies

    @State private var viewModel: ProfileViewModel
    @State private var isEditingName = false
    @State private var draftName = ""
    @Environment(AppCoordinator.self) private var coordinator

    init(dependencies: AppDependencies, isSelected: Bool) {
        self.dependencies = dependencies
        self.isSelected = isSelected
        _viewModel = State(initialValue: ProfileViewModel(
            repository: dependencies.profile,
            statistics: dependencies.statistics,
            achievementService: dependencies.achievements,
            formatter: dependencies.formatter
        ))
    }

    var body: some View {
        @Bindable var coordinator = coordinator
        NavigationStack(path: $coordinator.profilePath) {
            ScreenScaffold(title: "Profile", errorMessage: viewModel.errorMessage) {
                identity
                VStack(spacing: AppSpacing.sm) {
                    SectionHeader(title: "Lifetime")
                    StatGrid(items: viewModel.items)
                }
                links
                Text("UNDISCOVERED \(AppVersion.current.displayText)")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(maxWidth: .infinity)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ProfileRoute.self) { route in
                switch route {
                case .settings: SettingsView(dependencies: dependencies)
                case .privacy: PrivacyView(dependencies: dependencies)
                }
            }
        }
        // Reloads after returning from Privacy too, where data can be deleted.
        .task(id: ReloadTrigger(isSelected: isSelected, path: coordinator.profilePath)) {
            if isSelected, coordinator.profilePath.isEmpty { await viewModel.load() }
        }
        .alert("Explorer name", isPresented: $isEditingName) {
            TextField("Name", text: $draftName)
            Button("Cancel", role: .cancel) {}
            Button("Save") { Task { await viewModel.rename(to: draftName) } }
        } message: {
            Text("Up to \(ExplorerProfile.maximumNameLength) characters. Stored only on this iPhone.")
        }
    }

    private var identity: some View {
        HStack(spacing: AppSpacing.md) {
            ExplorerAvatar(initials: viewModel.profile?.initials ?? "")
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(viewModel.name)
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(AppColors.textPrimary)
                if let profile = viewModel.profile {
                    Text("Since \(profile.createdAt, format: .dateTime.month(.wide).year())")
                        .font(AppTypography.label)
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            Spacer()
            Button {
                draftName = viewModel.name
                isEditingName = true
            } label: {
                Image(systemName: "pencil")
                    .frame(width: AppSize.touchTarget, height: AppSize.touchTarget)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Edit name")
        }
    }

    private var links: some View {
        VStack(spacing: 0) {
            NavigationRow(
                title: "Achievements",
                detail: viewModel.achievements.isEmpty ? nil : viewModel.achievementSummary,
                symbolName: "trophy"
            ) { coordinator.select(.achievements) }
            RowDivider()
            NavigationRow(title: "Settings", symbolName: "gearshape") { coordinator.openProfile(.settings) }
            RowDivider()
            NavigationRow(title: "Privacy", symbolName: "hand.raised") { coordinator.openProfile(.privacy) }
        }
        .cardSurface()
    }
}

private struct ReloadTrigger: Equatable {
    let isSelected: Bool
    let path: [ProfileRoute]
}

private struct ExplorerAvatar: View {
    let initials: String

    var body: some View {
        ZStack {
            Hexagon().fill(AppColors.card)
            Hexagon().strokeBorder(AppColors.accent.opacity(0.6), lineWidth: 1.5)
            if initials.isEmpty {
                Image(systemName: "person.fill")
            } else {
                Text(initials)
            }
        }
        .font(AppTypography.sectionTitle)
        .foregroundStyle(AppColors.accent)
        .frame(width: 76, height: 76)
        .accessibilityHidden(true)
    }
}
