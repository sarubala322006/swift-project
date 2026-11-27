import SwiftData
import UIKit
import UserNotifications
import XCTest
@testable import WarrantyGadgetVault

@MainActor
final class GadgetServiceTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!
    private var tempReceiptDir: URL!
    private var receiptStore: ReceiptImageStore!
    private var service: GadgetService!
    private var calendar: Calendar!
    private var referenceDate: Date!

    override func setUp() async throws {
        try await super.setUp()
        container = try PersistenceController.makeContainer(inMemory: true)
        context = container.mainContext
        tempReceiptDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ReceiptTests-\(UUID().uuidString)", isDirectory: true)
        receiptStore = ReceiptImageStore(directoryURL: tempReceiptDir)
        service = GadgetService(
            modelContext: context,
            receiptStore: receiptStore,
            notificationService: NoOpNotificationService()
        )

        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        referenceDate = calendar.date(from: DateComponents(year: 2026, month: 6, day: 15))!
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: tempReceiptDir)
        service = nil
        context = nil
        container = nil
        try await super.tearDown()
    }

    func testCreateFetchUpdateDeleteGadgetAndReceiptCleanup() throws {
        let imageData = makeTestPNGData()
        let draft = GadgetDraft(
            productName: "MacBook Air M4",
            brand: "Apple",
            category: .laptop,
            purchaseDate: referenceDate,
            warrantyDurationMonths: 12,
            serialNumber: "MBA-12345",
            retailerName: "Apple Store",
            retailerContact: "support@apple.com",
            notes: "Work laptop",
            receiptImageData: imageData
        )

        let created = try service.createGadget(from: draft)
        let savedFileName = created.receiptImageFileName
        XCTAssertNotNil(savedFileName)
        XCTAssertTrue(receiptStore.fileExists(fileName: savedFileName))

        let fetched = try service.fetchAllGadgets()
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched.first?.productName, "MacBook Air M4")

        // Update gadget and remove receipt
        let updateDraft = GadgetDraft(
            productName: "MacBook Pro 14",
            brand: "Apple",
            category: .laptop,
            purchaseDate: referenceDate,
            warrantyDurationMonths: 24,
            serialNumber: "MBP-999",
            retailerName: "Best Buy",
            retailerContact: "800-555-0100",
            notes: "Upgraded model",
            receiptImageData: nil,
            removeExistingReceipt: true
        )
        try service.updateGadget(created, with: updateDraft)

        XCTAssertEqual(created.productName, "MacBook Pro 14")
        XCTAssertEqual(created.warrantyDurationMonths, 24)
        XCTAssertNil(created.receiptImageFileName)
        XCTAssertFalse(receiptStore.fileExists(fileName: savedFileName))

        // Delete gadget
        try service.deleteGadget(created)
        XCTAssertTrue(try service.fetchAllGadgets().isEmpty)
    }

    func testDuplicateAndMissingSerialNumbersAreSupported() throws {
        let missingSerial = GadgetDraft(
            productName: "Toaster Oven",
            brand: "Breville",
            category: .homeAppliance,
            purchaseDate: referenceDate,
            warrantyDurationMonths: 12,
            serialNumber: "",
            retailerName: "",
            retailerContact: "",
            notes: ""
        )
        let dup1 = GadgetDraft(
            productName: "AirPods Pro",
            brand: "Apple",
            category: .audio,
            purchaseDate: referenceDate,
            warrantyDurationMonths: 12,
            serialNumber: "SAME-SN",
            retailerName: "",
            retailerContact: "",
            notes: ""
        )
        let dup2 = GadgetDraft(
            productName: "AirPods Pro Backup",
            brand: "Apple",
            category: .audio,
            purchaseDate: referenceDate,
            warrantyDurationMonths: 12,
            serialNumber: "SAME-SN",
            retailerName: "",
            retailerContact: "",
            notes: ""
        )

        try service.createGadget(from: missingSerial)
        try service.createGadget(from: dup1)
        try service.createGadget(from: dup2)

        XCTAssertEqual(try service.fetchAllGadgets().count, 3)
    }

    func testDashboardStatisticsAndEmptyState() throws {
        let emptyStats = GadgetService.calculateDashboardStatistics(from: [], referenceDate: referenceDate, calendar: calendar)
        XCTAssertEqual(emptyStats, DashboardStatistics(totalGadgets: 0, activeWarranties: 0, expiringSoonWarranties: 0, expiredWarranties: 0))

        // Active: expires in 90 days
        let activePurchase = calendar.date(byAdding: .month, value: -9, to: referenceDate)!
        // Expiring soon: expires in 10 days
        let expSoonExpiry = calendar.date(byAdding: .day, value: 10, to: referenceDate)!
        let expSoonPurchase = calendar.date(byAdding: .month, value: -12, to: expSoonExpiry)!
        // Expired: expired 5 days ago
        let expiredExpiry = calendar.date(byAdding: .day, value: -5, to: referenceDate)!
        let expiredPurchase = calendar.date(byAdding: .month, value: -12, to: expiredExpiry)!

        let gadgets = [
            Gadget(productName: "Phone", brand: "Apple", category: .mobile, purchaseDate: activePurchase, warrantyDurationMonths: 12),
            Gadget(productName: "Vacuum", brand: "Dyson", category: .homeAppliance, purchaseDate: expSoonPurchase, warrantyDurationMonths: 12),
            Gadget(productName: "Headphones", brand: "Sony", category: .audio, purchaseDate: expiredPurchase, warrantyDurationMonths: 12)
        ]

        let stats = GadgetService.calculateDashboardStatistics(from: gadgets, referenceDate: referenceDate, calendar: calendar)
        XCTAssertEqual(stats.totalGadgets, 3)
        XCTAssertEqual(stats.activeWarranties, 1)
        XCTAssertEqual(stats.expiringSoonWarranties, 1)
        XCTAssertEqual(stats.expiredWarranties, 1)
    }

    func testSearchAndCategoryAndStatusFiltering() {
        let activePurchase = calendar.date(byAdding: .month, value: -2, to: referenceDate)!
        let expiredPurchase = calendar.date(byAdding: .month, value: -20, to: referenceDate)!

        let phone = Gadget(productName: "Pixel 9", brand: "Google", category: .mobile, purchaseDate: activePurchase, warrantyDurationMonths: 12, serialNumber: "PIX-001")
        let laptop = Gadget(productName: "ThinkPad X1", brand: "Lenovo", category: .laptop, purchaseDate: activePurchase, warrantyDurationMonths: 24, serialNumber: "LEN-777")
        let speaker = Gadget(productName: "Era 100", brand: "Sonos", category: .audio, purchaseDate: expiredPurchase, warrantyDurationMonths: 12, serialNumber: "SON-333")

        let all = [phone, laptop, speaker]

        XCTAssertEqual(GadgetService.filterGadgets(all, searchQuery: "len-777", referenceDate: referenceDate, calendar: calendar).map(\.productName), ["ThinkPad X1"])
        XCTAssertEqual(GadgetService.filterGadgets(all, searchQuery: "google", referenceDate: referenceDate, calendar: calendar).map(\.productName), ["Pixel 9"])
        XCTAssertEqual(GadgetService.filterGadgets(all, searchQuery: "", category: .audio, referenceDate: referenceDate, calendar: calendar).map(\.productName), ["Era 100"])
        XCTAssertEqual(GadgetService.filterGadgets(all, searchQuery: "", status: .expired, referenceDate: referenceDate, calendar: calendar).map(\.productName), ["Era 100"])
        XCTAssertEqual(GadgetService.filterGadgets(all, searchQuery: "pixel", category: .laptop, status: .active, referenceDate: referenceDate, calendar: calendar).count, 0)
    }

    private func makeTestPNGData() -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20))
        let image = renderer.image { ctx in
            UIColor.systemBlue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
        }
        return image.pngData() ?? Data()
    }
}

private final class NoOpNotificationService: NotificationScheduling, @unchecked Sendable {
    func requestAuthorization() async -> Bool { false }
    func authorizationStatus() async -> UNAuthorizationStatus { .notDetermined }
    @MainActor func scheduleWarrantyReminders(for gadget: Gadget) async {}
    func cancelReminders(for gadgetID: UUID) async {}
    func cancelAllReminders() async {}
}
