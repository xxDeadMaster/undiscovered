import Foundation
import Observation

/// Chooses which discoveries the Explore map shows: the user's own, or the developer tools' test data.
///
/// The two live in separate databases with separate engines. My World, Profile, Journeys and
/// Achievements only ever read the real one.
@MainActor
@Observable
final class DiscoverySource {
    let real: any DiscoveryEngineProtocol
    /// Nil in production builds.
    let test: TestDiscoveries?
    private(set) var showsTestData = false

    init(real: any DiscoveryEngineProtocol, test: TestDiscoveries? = nil) {
        self.real = real
        self.test = test
    }

    var active: any DiscoveryEngineProtocol {
        if showsTestData, let test { return test.engine }
        return real
    }

    func setShowsTestData(_ isShown: Bool) {
        showsTestData = isShown && test != nil
    }
}

/// The isolated engine behind the developer tools.
@MainActor
struct TestDiscoveries {
    let engine: any DiscoveryEngineProtocol
    private let dataManagement: any DataManagementRepository

    init(repository: any DiscoveryRepository, dataManagement: any DataManagementRepository) {
        engine = DiscoveryEngine(repository: repository)
        self.dataManagement = dataManagement
    }

    func discover(_ cells: [CellID]) async throws {
        try await engine.discover(cells, type: .developmentTest, journeyID: nil)
    }

    /// Deletes the test database's contents. Real discoveries are in another database.
    func reset() async throws {
        try await dataManagement.deleteAllData()
        try await engine.reload()
    }
}
