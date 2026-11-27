import Foundation
import SwiftData
import UIKit

enum PersistenceError: LocalizedError {
    case containerInitializationFailed(Error)
    case imageEncodingFailed
    case imageSaveFailed(Error)

    var errorDescription: String? {
        switch self {
        case .containerInitializationFailed(let error):
            return "Unable to initialize local database: \(error.localizedDescription)"
        case .imageEncodingFailed:
            return "Unable to compress the selected receipt image."
        case .imageSaveFailed(let error):
            return "Unable to save receipt image: \(error.localizedDescription)"
        }
    }
}

final class PersistenceController: @unchecked Sendable {
    static let shared = PersistenceController()

    let container: ModelContainer

    private init() {
        do {
            container = try Self.makeContainer(inMemory: false)
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error.localizedDescription)")
        }
    }

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([
            Gadget.self,
            ServiceRecord.self
        ])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            throw PersistenceError.containerInitializationFailed(error)
        }
    }
}

final class ReceiptImageStore: Sendable {
    private let directoryURL: URL

    init(directoryURL: URL? = nil) {
        if let directoryURL {
            self.directoryURL = directoryURL
        } else {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.directoryURL = docs.appendingPathComponent(AppConstants.receiptsDirectoryName, isDirectory: true)
        }
    }

    func saveImageData(_ data: Data) throws -> String {
        guard let image = UIImage(data: data),
              let jpegData = image.jpegData(compressionQuality: 0.78) else {
            throw PersistenceError.imageEncodingFailed
        }

        try ensureDirectoryExists()
        let fileName = "receipt_\(UUID().uuidString).jpg"
        let destinationURL = directoryURL.appendingPathComponent(fileName)

        do {
            try jpegData.write(to: destinationURL, options: [.atomic])
            return fileName
        } catch {
            throw PersistenceError.imageSaveFailed(error)
        }
    }

    func loadImage(fileName: String?) -> UIImage? {
        guard let fileName, !fileName.isEmpty else { return nil }
        let fileURL = directoryURL.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        return UIImage(contentsOfFile: fileURL.path)
    }

    func fileExists(fileName: String?) -> Bool {
        guard let fileName, !fileName.isEmpty else { return false }
        let fileURL = directoryURL.appendingPathComponent(fileName)
        return FileManager.default.fileExists(atPath: fileURL.path)
    }

    func deleteImageIfExists(fileName: String?) {
        guard let fileName, !fileName.isEmpty else { return }
        let fileURL = directoryURL.appendingPathComponent(fileName)
        if FileManager.default.fileExists(atPath: fileURL.path) {
            try? FileManager.default.removeItem(at: fileURL)
        }
    }

    private func ensureDirectoryExists() throws {
        if !FileManager.default.fileExists(atPath: directoryURL.path) {
            try FileManager.default.createDirectory(
                at: directoryURL,
                withIntermediateDirectories: true
            )
        }
    }
}
