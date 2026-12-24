import SwiftUI

/// Every tunable value of the discovery map, in one place.
struct DiscoveryConfiguration: Sendable {
    struct Cells: Sendable {
        /// Resolution for new discoveries. 10 gives cells roughly 150 m across.
        ///
        /// Changing this never deletes data. Stored cells keep their own resolution, still open the
        /// fog, and still count as discovered. See docs/ARCHITECTURE.md before changing it.
        var resolution = 10
        /// Rings of neighbors in the developer tools' small test region.
        var testRegionRings = 4
    }

    struct Fog: Sendable {
        var color = AppColors.fog
        var opacity = 0.88
        var revealDuration: TimeInterval = 1.2
        var edge = AppColors.accent
        var edgeOpacity = 0.55
        var boundaries = BoundaryVisibility.discoveredEdge
    }

    enum BoundaryVisibility: Sendable {
        case hidden
        /// A thin line where discovered ground meets fog.
        case discoveredEdge
        /// Also outlines every discovered cell.
        case allCells
    }

    struct Limits: Sendable {
        /// Below this width on screen, cells are drawn as plain squares.
        var minimumHexagonPoints = 8.0
        /// Below this width on screen, neighboring cells are merged into dots.
        var minimumBlockPoints = 2.0
        /// Larger regions are not enumerated cell by cell.
        var maximumRegionCells = 6_000
        /// Bigger batches appear at once instead of fading.
        var maximumAnimatedCells = 500
    }

    struct Cache: Sendable {
        /// Hexagon outlines kept in memory. The system may drop them sooner when memory is low.
        var geometryCount = 20_000
        /// Zoom levels whose merged dots are kept. MapKit itself caches the finished tiles.
        var detailLevelCount = 4
    }

    static let supportedResolutions = [9, 10]
    static let standard = DiscoveryConfiguration()

    var cells = Cells()
    var fog = Fog()
    var limits = Limits()
    var cache = Cache()
}
