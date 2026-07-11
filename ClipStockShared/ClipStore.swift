import Foundation
import SwiftData
import UIKit

/// SwiftDataとApp Group内ファイル保存をまとめて扱うリポジトリです。
/// 本体アプリとShare Extensionの両方から同じ保存先を利用します。
@MainActor
final class ClipStore {
    static let shared = ClipStore()

    let container: ModelContainer
    private let context: ModelContext
    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager

        let schema = Schema([ClipRecord.self])
        let configuration = ModelConfiguration(
            "ClipStockSharedStore",
            schema: schema,
            groupContainer: .identifier(AppGroup.identifier)
        )

        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
            context = ModelContext(container)
            try prepareDirectories()
        } catch {
            fatalError("ClipStockの保存領域を初期化できませんでした: \(error.localizedDescription)")
        }
    }

    func fetchRecords() throws -> [ClipRecord] {
        let descriptor = FetchDescriptor<ClipRecord>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    @discardableResult
    func saveText(_ text: String) throws -> ClipRecord {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let record = ClipRecord(kind: .text, text: trimmed)
        context.insert(record)
        try context.save()
        return record
    }

    @discardableResult
    func saveURL(_ url: URL) throws -> ClipRecord {
        let record = ClipRecord(kind: .url, text: url.absoluteString, contentType: "public.url")
        context.insert(record)
        try context.save()
        return record
    }

    @discardableResult
    func saveImage(_ image: UIImage) throws -> ClipRecord {
        try prepareDirectories()

        let fileName = "\(UUID().uuidString).jpg"
        let fileURL = AppGroup.imageDirectoryURL.appendingPathComponent(fileName)

        guard let data = image.jpegData(compressionQuality: 0.9) else {
            throw ClipStoreError.imageEncodingFailed
        }

        try data.write(to: fileURL, options: [.atomic])

        let record = ClipRecord(
            kind: .image,
            fileName: fileName,
            originalFileName: fileName,
            contentType: "public.jpeg"
        )
        context.insert(record)
        try context.save()
        return record
    }

    func image(for record: ClipRecord) -> UIImage? {
        guard record.kind == .image, let fileName = record.fileName else {
            return nil
        }

        let url = AppGroup.imageDirectoryURL.appendingPathComponent(fileName)
        return UIImage(contentsOfFile: url.path)
    }

    func delete(_ record: ClipRecord) throws {
        if record.kind == .image, let fileName = record.fileName {
            let url = AppGroup.imageDirectoryURL.appendingPathComponent(fileName)
            try? fileManager.removeItem(at: url)
        }

        context.delete(record)
        try context.save()
    }

    private func prepareDirectories() throws {
        try fileManager.createDirectory(
            at: AppGroup.imageDirectoryURL,
            withIntermediateDirectories: true
        )
    }
}

enum ClipStoreError: LocalizedError {
    case imageEncodingFailed

    var errorDescription: String? {
        switch self {
        case .imageEncodingFailed:
            return "画像データの変換に失敗しました。"
        }
    }
}

