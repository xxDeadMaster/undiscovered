import Foundation

enum AchievementCatalog {
    static let metersPerMile = 1_609.344

    static let all: [AchievementDefinition] = [
        AchievementDefinition(
            id: "first-steps",
            title: "First Steps",
            details: "Discover your first geographic cell.",
            symbolName: "figure.walk",
            requirement: .cells(1)
        ),
        AchievementDefinition(
            id: "explorer",
            title: "Explorer",
            details: "Discover 100 cells.",
            symbolName: "safari.fill",
            requirement: .cells(100)
        ),
        AchievementDefinition(
            id: "adventurer",
            title: "Adventurer",
            details: "Discover 1,000 cells.",
            symbolName: "mountain.2.fill",
            requirement: .cells(1_000)
        ),
        AchievementDefinition(
            id: "wanderer",
            title: "Wanderer",
            details: "Discover 10,000 cells.",
            symbolName: "wind",
            requirement: .cells(10_000)
        ),
        AchievementDefinition(
            id: "city-explorer",
            title: "City Explorer",
            details: "Visit 10 distinct neighborhoods.",
            symbolName: "building.2.fill",
            requirement: .neighborhoods(10)
        ),
        AchievementDefinition(
            id: "road-tripper",
            title: "Road Tripper",
            details: "Travel 100 miles.",
            symbolName: "car.fill",
            requirement: .distanceMeters(100 * metersPerMile)
        ),
        // The first country is the one you start in, so a *new* country is the second.
        AchievementDefinition(
            id: "world-traveler",
            title: "World Traveler",
            details: "Discover a new country.",
            symbolName: "globe.americas.fill",
            requirement: .countries(2)
        ),
    ]
}
