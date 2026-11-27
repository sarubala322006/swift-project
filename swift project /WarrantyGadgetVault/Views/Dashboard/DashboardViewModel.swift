import Foundation
import Observation

@MainActor
@Observable
final class DashboardViewModel {
    func statistics(for gadgets: [Gadget], referenceDate: Date = .now) -> DashboardStatistics {
        GadgetService.calculateDashboardStatistics(from: gadgets, referenceDate: referenceDate)
    }

    func recentGadgets(from gadgets: [Gadget], limit: Int = 5) -> [Gadget] {
        GadgetService.recentGadgets(from: gadgets, limit: limit)
    }

    func greeting(for user: User?, date: Date = .now, calendar: Calendar = .current) -> String {
        let hour = calendar.component(.hour, from: date)
        let timeGreeting: String
        switch hour {
        case 5..<12:
            timeGreeting = "Good Morning"
        case 12..<17:
            timeGreeting = "Good Afternoon"
        default:
            timeGreeting = "Good Evening"
        }

        if let name = user?.fullName.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            let firstName = name.split(separator: " ").first.map(String.init) ?? name
            return "\(timeGreeting), \(firstName)"
        }
        return timeGreeting
    }
}
