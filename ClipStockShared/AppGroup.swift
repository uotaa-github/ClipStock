import Foundation

/// 本体アプリとShare Extensionで共有するApp Group設定です。
/// XcodeのSigning & Capabilitiesで、両ターゲットに同じApp Groupを追加してください。
enum AppGroup {
    static let identifier = "group.com.akihiko.clipstock"

    static var containerURL: URL {
        guard let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) else {
            fatalError("App Groupコンテナが見つかりません。App Group IDとSigning設定を確認してください。")
        }
        return url
    }

    static var imageDirectoryURL: URL {
        containerURL.appendingPathComponent("Images", isDirectory: true)
    }
}
