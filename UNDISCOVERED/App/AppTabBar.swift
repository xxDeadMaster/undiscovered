import SwiftUI

struct AppTabBar: View {
    let selection: AppTab
    let onSelect: (AppTab) -> Void

    @Namespace private var indicator

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                item(tab)
            }
        }
        .padding(.horizontal, AppSpacing.xxs)
        .background(AppColors.surface.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) {
            Rectangle().fill(AppColors.hairline).frame(height: 1)
        }
        .sensoryFeedback(.selection, trigger: selection)
        // Five labels share one row, so growth stops before they would be cut off.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func item(_ tab: AppTab) -> some View {
        let isSelected = tab == selection
        return Button { onSelect(tab) } label: {
            VStack(spacing: AppSpacing.xxs) {
                Image(systemName: isSelected ? tab.selectedSymbolName : tab.symbolName)
                    .font(.system(.body, weight: .medium))
                    .frame(height: 24)
                Text(tab.title)
                    .font(AppTypography.tabLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isSelected ? AppColors.accent : AppColors.textSecondary)
            .frame(maxWidth: .infinity, minHeight: 54)
            .overlay(alignment: .top) {
                if isSelected {
                    Capsule()
                        .fill(AppColors.accent)
                        .frame(width: 28, height: 3)
                        .matchedGeometryEffect(id: "indicator", in: indicator)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("tab-\(tab.rawValue)")
    }
}
