import UIKit
import XCTest
@testable import UNDISCOVERED

/// A misspelled SF Symbol name shows nothing and reports no error, so check them here.
@MainActor
final class SymbolTests: XCTestCase {
    func testSymbolsExist() async {
        let repository = MockRepository()
        let world = MyWorldViewModel(statistics: repository, places: repository, formatter: .testMetric)
        let states: [TrackingState] = [.disabled, .permissionRequired, .ready, .tracking, .paused]
        var names: [String] = [
            "externaldrive.badge.exclamationmark", "arrow.triangle.2.circlepath", "hand.raised",
            "gearshape", "gear", "iphone", "pencil", "lock.fill", "location", "chevron.right",
            "play.fill", "pause.fill", "stop.fill", "plus", "minus", "exclamationmark.triangle.fill",
        ]
        names += AppTab.allCases.map(\.symbolName)
        names += AppTab.allCases.map(\.selectedSymbolName)
        names += AchievementCatalog.all.map(\.symbolName)
        names += MapPresentation.allCases.map(\.symbolName)
        names += states.map(\.symbolName)
        names += world.items.map(\.symbolName)

        for name in names {
            XCTAssertNotNil(UIImage(systemName: name), "Missing SF Symbol: \(name)")
        }
    }
}
