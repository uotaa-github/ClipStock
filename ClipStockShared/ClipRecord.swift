import Foundation
import SwiftData

/// 履歴1件分の永続化モデルです。
/// 画像などのバイナリはDBへ直接入れず、App Group内のファイルパスだけを保持します。
@Model
final class ClipRecord {
    @Attribute(.unique) var id: UUID
    var kindRawValue: String
    var text: String?
    var fileName: String?
    var originalFileName: String?
    var contentType: String?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        kind: ClipKind,
        text: String? = nil,
        fileName: String? = nil,
        originalFileName: String? = nil,
        contentType: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.kindRawValue = kind.rawValue
        self.text = text
        self.fileName = fileName
        self.originalFileName = originalFileName
        self.contentType = contentType
        self.createdAt = createdAt
    }

    var kind: ClipKind {
        ClipKind(rawValue: kindRawValue) ?? .file
    }
}

