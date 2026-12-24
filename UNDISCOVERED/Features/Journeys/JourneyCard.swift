import SwiftUI

struct JourneyCard: View {
    let journey: Journey
    let formatter: MetricFormatter

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(journey.startDate, format: .dateTime.weekday(.wide).day().month(.wide).year())
                    .font(AppTypography.cardTitle)
                    .foregroundStyle(AppColors.textPrimary)
                if let route = journey.routeDescription {
                    Text(route)
                        .font(AppTypography.label)
                        .foregroundStyle(AppColors.textSecondary)
                }
                if let status = journey.inProgressLabel {
                    Text(status)
                        .font(AppTypography.label)
                        .foregroundStyle(AppColors.warning)
                }
            }
            HStack(alignment: .top) {
                metric(formatter.distance(meters: journey.distanceMeters), "Distance")
                metric(formatter.duration(journey.duration), "Time")
                metric(formatter.count(journey.newCellCount), "New cells")
            }
        }
        .padding(AppSpacing.md)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    private func metric(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(AppTypography.compactNumber)
                .foregroundStyle(AppColors.textPrimary)
            Text(label)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension Journey {
    var routeDescription: String? {
        switch (startPlaceName, endPlaceName) {
        case let (start?, end?) where start != end: "\(start) to \(end)"
        case let (place?, _), let (nil, place?): place
        case (nil, nil): nil
        }
    }

    var inProgressLabel: String? {
        switch status {
        case .recording: "In progress"
        case .paused: "Paused"
        case .completed: nil
        }
    }
}
