import Foundation

/// 将来的なPDF、動画、任意ファイル追加を見据えた種別定義です。
enum ClipKind: String, Codable, CaseIterable, Identifiable {
    case text
    case url
    case image
    case pdf
    case video
    case file

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .text:
            return "テキスト"
        case .url:
            return "URL"
        case .image:
            return "画像"
        case .pdf:
            return "PDF"
        case .video:
            return "動画"
        case .file:
            return "ファイル"
        }
    }
}

