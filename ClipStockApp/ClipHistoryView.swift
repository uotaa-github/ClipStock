import SwiftUI
import UIKit

struct ClipHistoryView: View {
    @StateObject private var viewModel = ClipHistoryViewModel()

    var body: some View {
        NavigationStack {
            List {
                if viewModel.records.isEmpty {
                    ContentUnavailableView(
                        "履歴がありません",
                        systemImage: "doc.on.clipboard",
                        description: Text("共有シートからテキスト、URL、画像をClipStockへ保存できます。")
                    )
                } else {
                    ForEach(viewModel.records) { record in
                        Button {
                            viewModel.copyToPasteboard(record)
                        } label: {
                            ClipRowView(
                                record: record,
                                image: viewModel.image(for: record),
                                isCopied: viewModel.copiedRecordID == record.id
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete(perform: viewModel.deleteRecords)
                }
            }
            .navigationTitle("ClipStock")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    EditButton()
                }
            }
            .refreshable {
                viewModel.load()
            }
            .onAppear {
                viewModel.load()
            }
            .alert("エラー", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }
}

struct ClipRowView: View {
    let record: ClipRecord
    let image: UIImage?
    let isCopied: Bool

    var body: some View {
        HStack(spacing: 12) {
            thumbnail

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: iconName)
                        .foregroundStyle(.secondary)
                    Text(record.kind.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if isCopied {
                        Label("コピー済み", systemImage: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }

                Text(primaryText)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(3)

                Text(record.createdAt, style: .date)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        } else {
            Image(systemName: iconName)
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Color.accentColor)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private var primaryText: String {
        switch record.kind {
        case .text, .url:
            return record.text?.isEmpty == false ? record.text! : "(空のテキスト)"
        case .image:
            return record.originalFileName ?? "画像"
        case .pdf, .video, .file:
            return record.originalFileName ?? record.text ?? "ファイル"
        }
    }

    private var iconName: String {
        switch record.kind {
        case .text:
            return "text.alignleft"
        case .url:
            return "link"
        case .image:
            return "photo"
        case .pdf:
            return "doc.richtext"
        case .video:
            return "film"
        case .file:
            return "doc"
        }
    }
}

#Preview {
    ClipHistoryView()
}
