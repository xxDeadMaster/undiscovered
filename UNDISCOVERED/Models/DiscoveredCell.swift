import Foundation

/// Stable identifier of a geographic cell: an H3 index. The index contains its own resolution,
/// so cells recorded at different resolutions can be stored side by side.
struct CellID: Hashable, Sendable, CustomStringConvertible {
    let rawValue: UInt64

    init(rawValue: UInt64) { self.rawValue = rawValue }

    /// Reads H3's standard hexadecimal form.
    init?(_ text: String) {
        guard let value = UInt64(text, radix: 16) else { return nil }
        rawValue = value
    }

    var description: String { String(rawValue, radix: 16) }
}

enum CellState: Equatable, Sendable {
    /// Not uncovered yet.
    case undiscovered
    /// Revealed on the map. Does not imply the user was physically inside the cell.
    case discovered
    /// Physically visited, according to Phase 3's GPS rules.
    case visited
}

/// How a cell came to be discovered.
enum DiscoveryType: String, Codable, CaseIterable, Sendable {
    /// Recorded during a session the user started.
    case manualSession
    /// Recorded by automatic background exploration.
    case automatic
    /// Created by the developer tools. Never counted in real statistics.
    case developmentTest
}

/// A stored cell. Undiscovered cells are never stored: absence means undiscovered.
struct DiscoveredCell: Identifiable, Hashable, Sendable {
    let id: CellID
    var firstDiscoveredAt: Date
    /// Nil until the cell is physically visited.
    var lastVisitedAt: Date?
    var discoveryType: DiscoveryType
    var visitCount: Int
    var areaSquareMeters: Double

    var state: CellState { visitCount > 0 ? .visited : .discovered }
}

/// A request to store one newly revealed cell.
struct CellDiscovery: Hashable, Sendable {
    let cellID: CellID
    let date: Date
    let discoveryType: DiscoveryType
    let areaSquareMeters: Double
    let journeyID: Journey.ID?
}
