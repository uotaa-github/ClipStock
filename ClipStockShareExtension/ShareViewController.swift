import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
    private var didStartProcessing = false

    private let statusLabel: UILabel = {
        let label = UILabel()
        label.text = "ClipStockへ保存中..."
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .systemBackground
        view.addSubview(statusLabel)

        NSLayoutConstraint.activate([
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            statusLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        guard !didStartProcessing else {
            return
        }

        didStartProcessing = true
        Task {
            await handleSharedContent()
        }
    }

    private func handleSharedContent() async {
        guard let extensionItem = extensionContext?.inputItems.first as? NSExtensionItem,
              let attachments = extensionItem.attachments else {
            finish()
            return
        }

        do {
            // Obsidianなど一部アプリは、選択テキスト共有でもURL互換のItemProviderを含むことがあります。
            // 先にテキストを読むことで、URL読み込み待ちで共有元アプリを固めないようにします。
            if try await saveFirstText(from: attachments) {
                finish()
                return
            }

            if try await saveFirstURL(from: attachments) {
                finish()
                return
            }

            if try await saveFirstImage(from: attachments) {
                finish()
                return
            }

            finish()
        } catch {
            statusLabel.text = "保存に失敗しました\n\(error.localizedDescription)"
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                self?.finish()
            }
        }
    }

    private func saveFirstText(from providers: [NSItemProvider]) async throws -> Bool {
        let textTypeIdentifiers = [
            UTType.plainText.identifier,
            UTType.utf8PlainText.identifier,
            UTType.text.identifier,
            "public.utf8-plain-text"
        ]

        for provider in providers {
            if let text = try await provider.loadStringObjectWithTimeout() {
                try ClipStore.shared.saveText(text)
                return true
            }

            for typeIdentifier in textTypeIdentifiers where provider.hasItemConformingToTypeIdentifier(typeIdentifier) {
                guard let item = try await provider.loadItemWithTimeout(forTypeIdentifier: typeIdentifier) else {
                    continue
                }

                if let text = item as? String {
                    try ClipStore.shared.saveText(text)
                    return true
                }
                if let data = item as? Data, let text = String(data: data, encoding: .utf8) {
                    try ClipStore.shared.saveText(text)
                    return true
                }
            }
        }
        return false
    }

    private func saveFirstURL(from providers: [NSItemProvider]) async throws -> Bool {
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
            guard let item = try await provider.loadItemWithTimeout(forTypeIdentifier: UTType.url.identifier) else {
                continue
            }
            if let url = item as? URL {
                try ClipStore.shared.saveURL(url)
                return true
            }
            if let text = item as? String, let url = URL(string: text) {
                try ClipStore.shared.saveURL(url)
                return true
            }
        }
        return false
    }

    private func saveFirstImage(from providers: [NSItemProvider]) async throws -> Bool {
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
            guard let item = try await provider.loadItemWithTimeout(forTypeIdentifier: UTType.image.identifier) else {
                continue
            }

            if let image = item as? UIImage {
                try ClipStore.shared.saveImage(image)
                return true
            }

            if let url = item as? URL,
               let data = try? Data(contentsOf: url),
               let image = UIImage(data: data) {
                try ClipStore.shared.saveImage(image)
                return true
            }

            if let data = item as? Data, let image = UIImage(data: data) {
                try ClipStore.shared.saveImage(image)
                return true
            }
        }
        return false
    }

    private func finish() {
        DispatchQueue.main.async { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
        }
    }
}

private extension NSItemProvider {
    func loadStringObjectWithTimeout(timeout: TimeInterval = 2) async throws -> String? {
        guard canLoadObject(ofClass: NSString.self) else {
            return nil
        }

        return try await withCheckedThrowingContinuation { continuation in
            let state = ResumeState()

            loadObject(ofClass: NSString.self) { object, error in
                state.resumeOnce {
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: (object as? NSString).map(String.init))
                    }
                }
            }

            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                state.resumeOnce {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    func loadItemWithTimeout(
        forTypeIdentifier typeIdentifier: String,
        timeout: TimeInterval = 2
    ) async throws -> NSSecureCoding? {
        return try await withCheckedThrowingContinuation { continuation in
            let state = ResumeState()

            loadItem(forTypeIdentifier: typeIdentifier, options: nil) { item, error in
                state.resumeOnce {
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: item)
                    }
                }
            }

            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                state.resumeOnce {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    func loadItem(forTypeIdentifier typeIdentifier: String) async throws -> NSSecureCoding? {
        try await withCheckedThrowingContinuation { continuation in
            loadItem(forTypeIdentifier: typeIdentifier, options: nil) { item, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: item)
                }
            }
        }
    }
}

private final class ResumeState: @unchecked Sendable {
    private let lock = NSLock()
    private var didResume = false

    func resumeOnce(_ action: () -> Void) {
        lock.lock()
        defer { lock.unlock() }

        guard !didResume else {
            return
        }

        didResume = true
        action()
    }
}
