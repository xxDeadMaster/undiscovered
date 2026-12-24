import SwiftUI

struct PrimaryButton: View {
    let title: String
    var symbolName: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.xs) {
                if let symbolName { Image(systemName: symbolName) }
                Text(title)
            }
        }
        .buttonStyle(PrimaryButtonStyle())
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.button)
            .foregroundStyle(isEnabled ? AppColors.textOnAccent : AppColors.textSecondary)
            .frame(maxWidth: .infinity, minHeight: AppSize.button)
            .background(
                isEnabled ? AppColors.accent : AppColors.card,
                in: RoundedRectangle(cornerRadius: AppRadius.control, style: .continuous)
            )
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(AppMotion.standard, value: configuration.isPressed)
    }
}
