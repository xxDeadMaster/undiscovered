import Foundation

/// Keeps the state of every stored cell in memory for fast lookups, and writes changes through
/// to the repository. Storage always changes first, so memory never claims unsaved discoveries.
actor DiscoveryEngine: DiscoveryEngineProtocol {
    private struct Entry {
        var isVisited: Bool
        let center: GeoCoordinate
        let areaSquareMeters: Double
    }

    nonisolated let grid: any GeographicGrid
    nonisolated let configuration: DiscoveryConfiguration

    private let repository: any DiscoveryRepository
    private let now: @Sendable () -> Date

    private var entries: [CellID: Entry] = [:]
    private var totals = DiscoveryStatistics()
    /// Coarser resolutions present in storage, from before a resolution change.
    private var storedResolutions = Set<Int>()
    private var isLoaded = false
    private var generation = 0
    private var subscribers: [UUID: AsyncStream<DiscoveryEvent>.Continuation] = [:]

    init(
        repository: any DiscoveryRepository,
        grid: any GeographicGrid = H3GridManager(),
        configuration: DiscoveryConfiguration = .standard,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.repository = repository
        self.grid = grid
        self.configuration = configuration
        self.now = now
    }

    // MARK: Changing state

    @discardableResult
    func discover(
        _ cells: [CellID],
        type: DiscoveryType,
        journeyID: Journey.ID? = nil
    ) async throws -> [CellID] {
        try await loadIfNeeded()
        var requested = Set<CellID>()
        let date = now()
        let discoveries = cells
            .filter { requested.insert($0).inserted && !isKnown($0) }
            .map { cell in
                CellDiscovery(
                    cellID: cell, date: date, discoveryType: type,
                    areaSquareMeters: grid.areaSquareMeters(of: cell), journeyID: journeyID
                )
            }
        guard !discoveries.isEmpty else { return [] }

        // The repository has the final say on what is new, in case another call got there first.
        let startGeneration = generation
        let added = Set(try await repository.discover(discoveries))
        guard startGeneration == generation else { return Array(added) }

        let new = discoveries.filter { added.contains($0.cellID) && entries[$0.cellID] == nil }
        for discovery in new {
            insert(discovery.cellID, isVisited: false, areaSquareMeters: discovery.areaSquareMeters)
        }
        totals.newThisSession += new.count
        let newIDs = new.map(\.cellID)
        if !newIDs.isEmpty { publish(.discovered(newIDs)) }
        return newIDs
    }

    func markVisited(_ cell: CellID) async throws {
        try await loadIfNeeded()
        guard entries[cell] != nil else { throw DiscoveryError.notDiscovered(cell) }
        try await repository.markVisited(cell, at: now())
        guard let entry = entries[cell], !entry.isVisited else { return }
        entries[cell]?.isVisited = true
        totals.visitedCells += 1
        publish(.visited(cell))
    }

    func reload() async throws {
        generation += 1
        isLoaded = false
        entries = [:]
        totals = DiscoveryStatistics()
        storedResolutions = []
        try await loadIfNeeded()
        publish(.reloaded)
    }

    // MARK: Reading state

    func state(of cell: CellID) async throws -> CellState {
        try await loadIfNeeded()
        if let entry = entry(covering: cell) { return entry.isVisited ? .visited : .discovered }
        return .undiscovered
    }

    func allDiscoveredCells() async throws -> [CellID] {
        try await loadIfNeeded()
        return Array(entries.keys)
    }

    func discoveredCells(in region: GeoRegion) async throws -> [CellID] {
        try await loadIfNeeded()
        return entries.filter { region.contains($0.value.center) }.map(\.key)
    }

    func undiscoveredCells(in region: GeoRegion) async throws -> [CellID]? {
        try await loadIfNeeded()
        return cells(in: region)?.filter { !isKnown($0) }
    }

    func statistics() async throws -> DiscoveryStatistics {
        try await loadIfNeeded()
        return totals
    }

    func progress(in region: GeoRegion) async throws -> RegionProgress {
        try await loadIfNeeded()
        guard let cells = cells(in: region) else {
            let count = entries.values.reduce(0) { $0 + (region.contains($1.center) ? 1 : 0) }
            return RegionProgress(discovered: count, total: nil)
        }
        return RegionProgress(discovered: cells.filter(isKnown).count, total: cells.count)
    }

    func events() -> AsyncStream<DiscoveryEvent> {
        let id = UUID()
        let (stream, continuation) = AsyncStream<DiscoveryEvent>.makeStream()
        subscribers[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { [weak self] in await self?.removeSubscriber(id) }
        }
        return stream
    }

    // MARK: Private

    private func loadIfNeeded() async throws {
        guard !isLoaded else { return }
        let startGeneration = generation
        let stored = try await repository.discoveredCells()
        // Another call may have finished loading, or a reload started, while this one waited.
        guard startGeneration == generation else { return try await loadIfNeeded() }
        guard !isLoaded else { return }
        for cell in stored {
            insert(cell.id, isVisited: cell.state == .visited, areaSquareMeters: cell.areaSquareMeters)
        }
        isLoaded = true
    }

    private func insert(_ cell: CellID, isVisited: Bool, areaSquareMeters: Double) {
        entries[cell] = Entry(
            isVisited: isVisited, center: grid.center(of: cell), areaSquareMeters: areaSquareMeters
        )
        storedResolutions.insert(grid.resolution(of: cell))
        totals.discoveredCells += 1
        totals.visitedCells += isVisited ? 1 : 0
        totals.areaSquareMeters += areaSquareMeters
    }

    private func isKnown(_ cell: CellID) -> Bool { entry(covering: cell) != nil }

    /// The cell itself, or a larger stored cell around it from an earlier, coarser resolution.
    private func entry(covering cell: CellID) -> Entry? {
        if let entry = entries[cell] { return entry }
        let resolution = grid.resolution(of: cell)
        for coarser in storedResolutions where coarser < resolution {
            if let parent = grid.parent(of: cell, resolution: coarser), let entry = entries[parent] {
                return entry
            }
        }
        return nil
    }

    private func cells(in region: GeoRegion) -> [CellID]? {
        grid.cells(
            in: region,
            resolution: configuration.cells.resolution,
            containment: .center,
            limit: configuration.limits.maximumRegionCells
        )
    }

    private func publish(_ event: DiscoveryEvent) {
        subscribers.values.forEach { $0.yield(event) }
    }

    private func removeSubscriber(_ id: UUID) { subscribers[id] = nil }
}
