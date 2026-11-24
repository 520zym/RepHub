import AppKit
import SwiftUI
import DesignSystem
import RepositoryApplication

/// 只读图片预览：后台读取字节、主线程解码；默认适应窗口，可切换原始大小。
/// URL 仅来自已通过边界校验的工作区文件服务或应用私有历史快照。
struct ImageFilePreviewView: View {
    let url: URL
    let identity: WorkspaceSystemPreviewIdentity?
    let palette: CodePalette
    @State private var image: NSImage?
    @State private var failure: String?
    @State private var showsActualSize = false

    private struct LoadID: Hashable {
        let url: URL
        let identity: WorkspaceSystemPreviewIdentity?
    }

    var body: some View {
        Group {
            if let image {
                if showsActualSize {
                    ScrollView([.horizontal, .vertical]) {
                        Image(nsImage: image)
                            .padding(12)
                    }
                } else {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .padding(12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else if let failure {
                ContentUnavailableView("无法预览图片", systemImage: "photo", description: Text(failure))
                    .foregroundStyle(palette.secondary)
            } else {
                ProgressView("正在读取图片…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(palette.background)
        .overlay(alignment: .bottomTrailing) {
            if image != nil {
                Button(showsActualSize ? "适应窗口" : "原始大小") { showsActualSize.toggle() }
                    .font(.system(size: 11, weight: .medium))
                    .buttonStyle(.plain)
                    .foregroundStyle(palette.foreground)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(palette.secondary.opacity(0.14), in: Capsule())
                    .padding(10)
                    .help(showsActualSize ? "缩放回适应窗口" : "按像素 1:1 查看，可滚动")
            }
        }
        .task(id: LoadID(url: url, identity: identity)) {
            image = nil
            failure = nil
            let target = url
            do {
                let data = try await Task.detached(priority: .userInitiated) {
                    try Data(contentsOf: target)
                }.value
                guard !Task.isCancelled else { return }
                if let decoded = NSImage(data: data) {
                    image = decoded
                } else {
                    failure = "无法解码此图片格式。"
                }
            } catch is CancellationError {
            } catch {
                guard !Task.isCancelled else { return }
                failure = "读取图片失败：\(error.localizedDescription)"
            }
        }
    }
}
