import AppKit
import SwiftUI
import DesignSystem

/// 原生多行提交说明编辑器。固定可视高度后由 `TextEditor` 自己滚动，
/// 不把长说明截断，也不让外层滚动区抢走编辑滚动事件。
struct CommitMessageEditor: View {
    @Binding var text: String
    let palette: AppPalette
    let placeholder: String
    let height: CGFloat
    let isEnabled: Bool
    let help: String
    /// 实测的文本容器内偏移（lineFragmentPadding + textContainerOrigin + inset），
    /// 加上外层 padding 后与闪动光标精确重叠；不再按系统版本估算。
    @State private var caretOrigin = CGPoint(x: 5, y: 0)

    var body: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $text)
                .font(.system(size: 14))
                .lineSpacing(5)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 7)
                .padding(.vertical, 6)
                .accessibilityLabel("提交说明")
                .help(help)
                .disabled(!isEnabled)

            if text.isEmpty {
                Text(placeholder)
                    .font(.system(size: 14))
                    .foregroundStyle(palette.secondaryText)
                    .padding(.leading, 7 + caretOrigin.x)
                    .padding(.top, 6 + caretOrigin.y)
                    .allowsHitTesting(false)
            }
            TextEditorCaretOriginProbe(origin: $caretOrigin)
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(palette.controlBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// 向上查找本 TextEditor 的 NSTextView，读取真实首行原点；系统内边距变化时占位符自动跟随。
private struct TextEditorCaretOriginProbe: NSViewRepresentable {
    @Binding var origin: CGPoint

    func makeNSView(context: Context) -> NSView {
        let view = ProbeView()
        view.report = { point in
            DispatchQueue.main.async {
                if origin != point { origin = point }
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class ProbeView: NSView {
        var report: ((CGPoint) -> Void)?
        private var last: CGPoint?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            DispatchQueue.main.async { [weak self] in self?.measure() }
        }

        override func layout() {
            super.layout()
            measure()
        }

        private func measure() {
            var ancestor: NSView? = self
            var textView: NSTextView?
            while let current = ancestor, textView == nil {
                ancestor = current.superview
                textView = findTextView(in: current)
            }
            guard let tv = textView, let container = tv.textContainer else { return }
            let point = CGPoint(x: tv.textContainerOrigin.x + container.lineFragmentPadding,
                                y: tv.textContainerOrigin.y + tv.textContainerInset.height)
            if last != point {
                last = point
                report?(point)
            }
        }

        private func findTextView(in view: NSView) -> NSTextView? {
            if let tv = view as? NSTextView, tv.isEditable, tv.enclosingScrollView != nil { return tv }
            for sub in view.subviews {
                if let found = findTextView(in: sub) { return found }
            }
            return nil
        }
    }
}
