import SwiftUI

enum GadgetCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case mobile = "Mobile"
    case laptop = "Laptop"
    case homeAppliance = "Home Appliance"
    case audio = "Audio"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var sfSymbol: String {
        switch self {
        case .mobile:
            return "iphone"
        case .laptop:
            return "laptopcomputer"
        case .homeAppliance:
            return "washer"
        case .audio:
            return "headphones"
        }
    }

    var accentColor: Color {
        switch self {
        case .mobile:
            return Color(red: 0.16, green: 0.45, blue: 0.96)
        case .laptop:
            return Color(red: 0.36, green: 0.32, blue: 0.88)
        case .homeAppliance:
            return Color(red: 0.08, green: 0.58, blue: 0.62)
        case .audio:
            return Color(red: 0.78, green: 0.32, blue: 0.62)
        }
    }
}
