import Foundation
import SwiftData

@Model
final class ExplorerProfileRecord {
    var name: String
    var createdAt: Date

    init(name: String, createdAt: Date) {
        self.name = name
        self.createdAt = createdAt
    }

    var domain: ExplorerProfile { ExplorerProfile(name: name, createdAt: createdAt) }
}
