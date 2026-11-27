import Foundation
import UserNotifications

protocol NotificationScheduling: Sendable {
    func requestAuthorization() async -> Bool
    func authorizationStatus() async -> UNAuthorizationStatus
    @MainActor
    func scheduleWarrantyReminders(for gadget: Gadget) async
    func cancelReminders(for gadgetID: UUID) async
    func cancelAllReminders() async
}

final class NotificationService: NotificationScheduling, @unchecked Sendable {
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    @MainActor
    func scheduleWarrantyReminders(for gadget: Gadget) async {
        let gadgetID = gadget.id
        let productName = gadget.productName
        let brand = gadget.brand
        let expiryDate = gadget.warrantyExpiryDate

        await cancelReminders(for: gadgetID)

        let status = await authorizationStatus()
        guard status == .authorized || status == .provisional else {
            return
        }

        let offsets: [(daysBefore: Int, suffix: String, message: String)] = [
            (30, "30d", "\(brand) \(productName) warranty expires in 30 days."),
            (7, "7d", "\(brand) \(productName) warranty expires in 7 days."),
            (0, "0d", "\(brand) \(productName) warranty expires today.")
        ]

        let calendar = Calendar.current
        let now = Date.now

        for offset in offsets {
            guard let targetDay = calendar.date(byAdding: .day, value: -offset.daysBefore, to: expiryDate) else {
                continue
            }

            var components = calendar.dateComponents([.year, .month, .day], from: targetDay)
            components.hour = 9
            components.minute = 0

            guard let fireDate = calendar.date(from: components), fireDate > now else {
                continue
            }

            let content = UNMutableNotificationContent()
            content.title = "Warranty Reminder"
            content.body = offset.message
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let identifier = notificationIdentifier(for: gadgetID, suffix: offset.suffix)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

            try? await center.add(request)
        }
    }

    func cancelReminders(for gadgetID: UUID) async {
        let identifiers = ["30d", "7d", "0d"].map {
            notificationIdentifier(for: gadgetID, suffix: $0)
        }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func cancelAllReminders() async {
        center.removeAllPendingNotificationRequests()
    }

    private func notificationIdentifier(for gadgetID: UUID, suffix: String) -> String {
        "warranty-reminder-\(gadgetID.uuidString)-\(suffix)"
    }
}
