import Foundation

/// Whether an engine can record in this build.
enum DiscoveryEngineAvailability: Equatable, Sendable {
    case available
    case notImplemented
}

/// Published by a running engine so the map, stats and achievements can react.
enum DiscoveryEvent: Equatable, Sendable {
    case cellDiscovered(CellID)
    case cellRevisited(CellID)
    case journeyUpdated(Journey.ID)
}

enum DiscoveryEngineError: Error, Equatable {
    case notImplemented
}
