import SwiftUI

struct MapControls: View {
    let map: MapCoordinator
    let canRecenter: Bool

    var body: some View {
        VStack(spacing: AppSpacing.xs) {
            Menu {
                Picker("Map style", selection: presentation) {
                    ForEach(MapPresentation.allCases) { option in
                        Label(option.title, systemImage: option.symbolName).tag(option)
                    }
                }
            } label: {
                icon("square.3.layers.3d")
            }
            .mapSurface(radius: AppRadius.control)
            .accessibilityLabel("Map style")
            .accessibilityIdentifier("map-style")

            VStack(spacing: 0) {
                Button(action: map.zoomIn) { icon("plus") }
                    .accessibilityLabel("Zoom in")
                    .accessibilityIdentifier("zoom-in")
                Rectangle()
                    .fill(AppColors.hairline)
                    .frame(width: AppSize.touchTarget, height: 1)
                Button(action: map.zoomOut) { icon("minus") }
                    .accessibilityLabel("Zoom out")
                    .accessibilityIdentifier("zoom-out")
            }
            .mapSurface(radius: AppRadius.control)

            // Appears only when there is something to undo.
            if map.isTurned {
                Button(action: map.faceNorth) { icon("location.north.line.fill") }
                    .mapSurface(radius: AppRadius.control)
                    .accessibilityLabel("Face north")
                    .accessibilityIdentifier("face-north")
            }

            // Without permission there is no position to return to, so the button is left out.
            if canRecenter {
                Button(action: map.recenter) {
                    icon(map.isFollowingUser ? "location.fill" : "location")
                        .foregroundStyle(map.isFollowingUser ? AppColors.accent : AppColors.textPrimary)
                }
                .mapSurface(radius: AppRadius.control)
                .accessibilityLabel("Center on my location")
                .accessibilityIdentifier("recenter")
            }
        }
        .foregroundStyle(AppColors.textPrimary)
        .buttonStyle(.plain)
    }

    private var presentation: Binding<MapPresentation> {
        Binding(get: { map.presentation }, set: { map.setPresentation($0) })
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(.body, weight: .medium))
            .frame(width: AppSize.touchTarget, height: AppSize.touchTarget)
            .contentShape(Rectangle())
    }
}
