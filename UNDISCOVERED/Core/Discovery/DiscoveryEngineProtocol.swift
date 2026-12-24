import Foundation

/// Records exploration. Phase 3 supplies the real engine; screens only ever see this protocol.
protocol DiscoveryEngineProtocol: Sendable {
    var availability: DiscoveryEngineAvailability { get }
    var events: AsyncStream<DiscoveryEvent> { get }

    func startSession() async throws -> Journey.ID
    func pauseSession(_ id: Journey.ID) async throws
    func resumeSession(_ id: Journey.ID) async throws
    func endSession(_ id: Journey.ID) async throws
}

/// Geographic index. Phase 2/3 will implement this with H3.
protocol GeographicCellIndexing: Sendable {
    func cellID(containing coordinate: GeoCoordinate) -> CellID?
    func boundary(of cellID: CellID) -> [GeoCoordinate]
    func areaSquareMeters(of cellID: CellID) -> Double
}

/// Phase 1 engine: states plainly that recording does not exist yet, and records nothing.
struct UnimplementedDiscoveryEngine: DiscoveryEngineProtocol {
    let availability = DiscoveryEngineAvailability.notImplemented

    var events: AsyncStream<DiscoveryEvent> { AsyncStream { $0.finish() } }

    func startSession() async throws -> Journey.ID { throw DiscoveryEngineError.notImplemented }
    func pauseSession(_ id: Journey.ID) async throws { throw DiscoveryEngineError.notImplemented }
    func resumeSession(_ id: Journey.ID) async throws { throw DiscoveryEngineError.notImplemented }
    func endSession(_ id: Journey.ID) async throws { throw DiscoveryEngineError.notImplemented }
}
