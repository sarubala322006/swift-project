import Foundation
import SwiftData

@Model
final class ServiceRecord {
    var id: UUID
    var serviceDate: Date
    var serviceProvider: String
    var issueDescription: String
    var resolutionNotes: String
    var cost: Double
    var gadget: Gadget?

    init(
        id: UUID = UUID(),
        serviceDate: Date,
        serviceProvider: String,
        issueDescription: String,
        resolutionNotes: String = "",
        cost: Double = 0,
        gadget: Gadget? = nil
    ) {
        self.id = id
        self.serviceDate = serviceDate
        self.serviceProvider = serviceProvider
        self.issueDescription = issueDescription
        self.resolutionNotes = resolutionNotes
        self.cost = cost
        self.gadget = gadget
    }
}
