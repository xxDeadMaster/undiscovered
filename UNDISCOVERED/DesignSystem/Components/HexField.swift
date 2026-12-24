import SwiftUI

struct Hexagon: InsettableShape {
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width, rect.height) / 2 - inset
        let center = CGPoint(x: rect.midX, y: rect.midY)
        return Path { path in
            for corner in 0..<6 {
                let angle = CGFloat(corner) * .pi / 3 - .pi / 2
                let point = CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
                if corner == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
        }
    }

    func inset(by amount: CGFloat) -> Hexagon {
        Hexagon(inset: inset + amount)
    }
}

/// Unlit hexagonal cells fading into the dark: the app's picture of undiscovered ground.
/// Purely decorative. It never represents real cells.
struct HexField: View {
    var cellRadius: CGFloat = 22

    var body: some View {
        Canvas { context, size in
            let columnWidth = cellRadius * 3.0.squareRoot()
            let rowHeight = cellRadius * 1.5
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let rows = Int(size.height / rowHeight / 2) + 2
            let columns = Int(size.width / columnWidth / 2) + 2

            for row in -rows...rows {
                for column in -columns...columns {
                    let offset = row.isMultiple(of: 2) ? 0 : columnWidth / 2
                    let point = CGPoint(
                        x: center.x + CGFloat(column) * columnWidth + offset,
                        y: center.y + CGFloat(row) * rowHeight
                    )
                    let distance = hypot(
                        (point.x - center.x) / (size.width / 2),
                        (point.y - center.y) / (size.height / 2)
                    )
                    let rect = CGRect(
                        x: point.x - cellRadius,
                        y: point.y - cellRadius,
                        width: cellRadius * 2,
                        height: cellRadius * 2
                    )
                    context.stroke(
                        Hexagon(inset: 1.5).path(in: rect),
                        with: .color(AppColors.accent.opacity(0.4 * max(0, 1 - distance))),
                        lineWidth: 1
                    )
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
