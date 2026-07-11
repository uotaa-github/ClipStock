import Foundation
import UIKit

/// 履歴画面の状態管理を担当します。
/// Viewは表示に集中し、保存やコピー処理はViewModel経由で呼び出します。
@MainActor
final class ClipHistoryViewModel: ObservableObject {
    @Published private(set) var records: [ClipRecord] = []
    @Published var errorMessage: String?
    @Published var copiedRecordID: UUID?

    private let store: ClipStore

    init(store: ClipStore = .shared) {
        self.store = store
    }

    func load() {
        do {
            records = try store.fetchRecords()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func image(for record: ClipRecord) -> UIImage? {
        store.image(for: record)
    }

    func copyToPasteboard(_ record: ClipRecord) {
        switch record.kind {
        case .text:
            UIPasteboard.general.string = record.text
        case .url:
            if let text = record.text, let url = URL(string: text) {
                UIPasteboard.general.url = url
            } else {
                UIPasteboard.general.string = record.text
            }
        case .image:
            UIPasteboard.general.image = store.image(for: record)
        case .pdf, .video, .file:
            UIPasteboard.general.string = record.text
        }

        copiedRecordID = record.id
    }

    func deleteRecords(at offsets: IndexSet) {
        for index in offsets {
            do {
                try store.delete(records[index])
            } catch {
                errorMessage = error.localizedDescription
            }
        }
        load()
    }
}

