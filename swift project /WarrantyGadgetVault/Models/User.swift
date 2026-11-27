import Foundation

struct User: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    var fullName: String
    var email: String
    var notificationsEnabled: Bool
    var lastAuthenticatedAt: Date?

    init(
        id: UUID = UUID(),
        fullName: String,
        email: String,
        notificationsEnabled: Bool = false,
        lastAuthenticatedAt: Date? = nil
    ) {
        self.id = id
        self.fullName = fullName
        self.email = email
        self.notificationsEnabled = notificationsEnabled
        self.lastAuthenticatedAt = lastAuthenticatedAt
    }
}
