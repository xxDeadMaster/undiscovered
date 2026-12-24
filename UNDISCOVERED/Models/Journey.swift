import Foundation

enum JourneyStatus: String, Codable, CaseIterable, Sendable {
    case recording
    case paused
    case completed
}

/// A recorded exploration session.
struct Journey: Identifiable, Hashable, Sendable {
    let id: UUID
    var startDate: Date
    var endDate: Date?
    var distanceMeters: Double
    /// Active time in seconds. Excludes pauses, so it can be shorter than end minus start.
    var duration: TimeInterval
    var status: JourneyStatus
    var startPlaceName: String?
    var endPlaceName: String?
    /// Derived from stored cells when a journey is read; ignored when a journey is saved.
    var newCellCount: Int

    init(
        id: UUID = UUID(),
        startDate: Date,
        endDate: Date? = nil,
        distanceMeters: Double = 0,
        duration: TimeInterval = 0,
        status: JourneyStatus = .recording,
        startPlaceName: String? = nil,
        endPlaceName: String? = nil,
        newCellCount: Int = 0
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.distanceMeters = distanceMeters
        self.duration = duration
        self.status = status
        self.startPlaceName = startPlaceName
        self.endPlaceName = endPlaceName
        self.newCellCount = newCellCount
    }
}
