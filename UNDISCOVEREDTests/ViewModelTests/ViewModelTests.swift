import XCTest
@testable import UNDISCOVERED

@MainActor
final class ViewModelTests: XCTestCase {
    private func makeExplore(
        permission: LocationPermissionState,
        engine: any DiscoveryEngineProtocol = UnimplementedDiscoveryEngine(),
        repository: MockRepository = MockRepository()
    ) -> (ExploreViewModel, MockLocationService) {
        let location = MockLocationService(permission)
        let tracking = TrackingController(location: location, engine: engine, settingsRepository: repository)
        return (
            ExploreViewModel(
                statistics: repository, location: location, tracking: tracking, formatter: .testMetric
            ),
            location
        )
    }

    func testExploreAsksForLocationFirst() {
        let (viewModel, location) = makeExplore(permission: .notDetermined)
        XCTAssertEqual(viewModel.sessionControl, .locationAccess(.notDetermined))
        XCTAssertEqual(location.requestCount, 0, "Permission is never requested without a tap")
        viewModel.requestLocation()
        XCTAssertEqual(location.requestCount, 1)
    }

    func testExploreDoesNotOfferRecordingInPhaseOne() {
        let (viewModel, _) = makeExplore(permission: .whenInUse(.precise))
        guard case .startDisabled = viewModel.sessionControl else {
            return XCTFail("Start must be disabled while recording does not exist")
        }
    }

    func testExploreSessionControlsFollowTheEngine() async {
        let (viewModel, _) = makeExplore(permission: .whenInUse(.precise), engine: MockDiscoveryEngine())
        XCTAssertEqual(viewModel.sessionControl, .start)
        await viewModel.startSession()
        XCTAssertEqual(viewModel.sessionControl, .active)
        await viewModel.pauseSession()
        XCTAssertEqual(viewModel.sessionControl, .paused)
        await viewModel.endSession()
        XCTAssertEqual(viewModel.sessionControl, .start)
        XCTAssertNil(viewModel.errorMessage)
    }

    func testMyWorldEmptyState() async {
        let repository = MockRepository()
        let viewModel = MyWorldViewModel(statistics: repository, places: repository, formatter: .testMetric)
        XCTAssertFalse(viewModel.showsEmptyState, "Nothing is claimed before loading")
        await viewModel.load()
        XCTAssertTrue(viewModel.showsEmptyState)
        XCTAssertEqual(viewModel.worldPercent, "0%")
        XCTAssertEqual(viewModel.items.map(\.value), ["0", "0 km²", "0 km", "0", "0", "0"])
    }

    func testJourneysEmptyAndFilledStates() async {
        let empty = JourneysViewModel(repository: MockRepository(), formatter: .testMetric)
        await empty.load()
        XCTAssertTrue(empty.showsEmptyState)

        let journey = Journey(startDate: Fixture.date, status: .completed)
        let filled = JourneysViewModel(repository: MockRepository(journeys: [journey]), formatter: .testMetric)
        await filled.load()
        XCTAssertFalse(filled.showsEmptyState)
        XCTAssertEqual(filled.journeys, [journey])
    }

    func testLoadFailureIsAnErrorAndNotAnEmptyState() async {
        let viewModel = JourneysViewModel(repository: MockRepository(fails: true), formatter: .testMetric)
        await viewModel.load()
        XCTAssertFalse(viewModel.showsEmptyState)
        XCTAssertNotNil(viewModel.errorMessage)
    }

    func testAchievementsStartLocked() async throws {
        let repository = MockRepository()
        let viewModel = AchievementsViewModel(
            service: AchievementService(achievements: repository, statistics: repository),
            formatter: .testImperial
        )
        await viewModel.load()
        XCTAssertEqual(viewModel.summary, "0 of 7 unlocked")
        let roadTripper = try XCTUnwrap(viewModel.achievements.first { $0.id == "road-tripper" })
        XCTAssertEqual(viewModel.progressText(for: roadTripper), "0 mi of 100 mi")
    }

    func testProfileRename() async {
        let repository = MockRepository()
        let viewModel = ProfileViewModel(
            repository: repository, statistics: repository,
            achievementService: AchievementService(achievements: repository, statistics: repository),
            formatter: .testMetric
        )
        await viewModel.load()
        await viewModel.rename(to: "  Nova ")
        XCTAssertEqual(viewModel.name, "Nova")
        await viewModel.rename(to: "   ")
        XCTAssertEqual(viewModel.name, "Nova")
    }

    func testDeletingDataResetsLiveSettings() async throws {
        let repository = MockRepository()
        let tracking = TrackingController(
            location: MockLocationService(.denied), engine: UnimplementedDiscoveryEngine(),
            settingsRepository: repository
        )
        try await tracking.updateSettings { $0.trackingPaused = true }
        let viewModel = PrivacyViewModel(dataManagement: repository, tracking: tracking)
        await viewModel.deleteAllData()
        XCTAssertEqual(viewModel.deletionResult, .deleted)
        XCTAssertEqual(tracking.settings, .default)
    }

    func testNavigationKeepsLoadedTabsAndResetsProfileOnReselect() {
        let coordinator = AppCoordinator()
        XCTAssertEqual(coordinator.loadedTabs, [.explore])
        coordinator.openProfile(.settings)
        XCTAssertEqual(coordinator.selectedTab, .profile)
        coordinator.select(.journeys)
        XCTAssertEqual(coordinator.profilePath, [.settings], "Switching tabs keeps the place in Profile")
        XCTAssertEqual(coordinator.loadedTabs, [.explore, .profile, .journeys])
        coordinator.select(.profile)
        coordinator.select(.profile)
        XCTAssertEqual(coordinator.profilePath, [])
    }
}
