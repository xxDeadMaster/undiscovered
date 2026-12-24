import Foundation

/// Identifier of a geographic cell. Opaque to the app; Phase 2/3 will supply H3 indexes.
typealias CellID = String

/// How a cell came to be discovered.
enum DiscoveryType: String, Codable, CaseIterable, Sendable {
    /// Recorded during a session the user started.
    case manualSession
    /// Recorded by automatic background exploration.
    case automatic
}

/// A geographic area the user has physically entered. One value exists per cell ID.
struct DiscoveredCell: Identifiable, Hashable, Sendable {
    let id: CellID
    var firstDiscoveredAt: Date
    var lastVisitedAt: Date
    var discoveryType: DiscoveryType
    var visitCount: Int
    /// Area reported by the geographic index at discovery time (cell sizes vary by latitude).
    var areaSquareMeters: Double
}

/// A single entry into a cell, as reported by the discovery engine.
struct CellVisit: Hashable, Sendable {
    let cellID: CellID
    let date: Date
    let discoveryType: DiscoveryType
    let areaSquareMeters: Double
    let journeyID: Journey.ID?
}

enum CellVisitOutcome: Equatable, Sendable {
    case newlyDiscovered
    case revisited
}
