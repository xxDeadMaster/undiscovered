import Foundation

enum UnitSystem: Sendable {
    case metric
    case imperial
}

/// Turns raw values into display text. Inject a unit system and locale to test it.
struct MetricFormatter: Sendable {
    var units: UnitSystem
    var locale: Locale

    init(units: UnitSystem, locale: Locale = .current) {
        self.units = units
        self.locale = locale
    }

    func count(_ value: Int) -> String {
        number(Double(value), maximumFractionDigits: 0)
    }

    func distance(meters: Double) -> String {
        let value = units == .metric ? meters / 1_000 : meters / AchievementCatalog.metersPerMile
        return number(value, maximumFractionDigits: value < 100 ? 1 : 0) + (units == .metric ? " km" : " mi")
    }

    func area(squareMeters: Double) -> String {
        let squareKilometers = squareMeters / 1_000_000
        let value = units == .metric ? squareKilometers : squareKilometers / 2.589_988_110_336
        return number(value, maximumFractionDigits: value < 100 ? 2 : 0) + (units == .metric ? " km²" : " mi²")
    }

    /// Early progress is a tiny share of the planet, so small values keep more digits.
    func percent(fraction: Double) -> String {
        let percent = fraction * 100
        guard percent > 0 else { return "0%" }
        if percent < 0.000_001 { return "<" + number(0.000_001, maximumFractionDigits: 6) + "%" }
        return number(percent, maximumFractionDigits: percent < 0.01 ? 6 : 2) + "%"
    }

    func duration(_ seconds: TimeInterval) -> String {
        let totalMinutes = Int(max(seconds, 0)) / 60
        let (hours, minutes) = (totalMinutes / 60, totalMinutes % 60)
        if hours > 0 { return "\(hours)h \(minutes)m" }
        if totalMinutes > 0 { return "\(minutes)m" }
        return "\(Int(max(seconds, 0)))s"
    }

    private func number(_ value: Double, maximumFractionDigits: Int) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = maximumFractionDigits
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }
}
