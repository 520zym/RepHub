import AppKit
import Foundation
import SwiftUI
import DesignSystem

/// 基于 Foundation 原生 Markdown 解析（cmark-gfm，CommonMark + GFM 表格等）的文档渲染。
/// 解析在后台完成，产物是可 Sendable 的块模型；渲染按应用主题着色，未识别内容保留原文。
struct MarkdownInline: Equatable, Sendable {
    enum Style: Equatable, Sendable {
        case plain, bold, italic, boldItalic, code, strikethrough, link(String)
    }
    let text: String
    let style: Style
}

struct MarkdownBlock: Identifiable, Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case heading(level: Int)
        case paragraph
        case listItem(ordered: Bool, ordinal: Int, delimiter: String, indent: Int)
        case blockQuote
        case code(language: String?)
        case table(headers: [[MarkdownInline]], rows: [[[MarkdownInline]]])
        case thematicBreak
        case image(url: String, alt: String)
    }
    let id: Int
    let kind: Kind
    let inlines: [MarkdownInline]
    let raw: String
}

enum MarkdownDocumentParser {
    static func blocks(in text: String) -> [MarkdownBlock] {
        guard let attr = try? NSAttributedString(
            markdown: text,
            options: .init(interpretedSyntax: .full, failurePolicy: .returnPartiallyParsedIfPossible)
        ) else {
            return [MarkdownBlock(id: 0, kind: .paragraph, inlines: [MarkdownInline(text: text, style: .plain)], raw: text)]
        }
        var result: [MarkdownBlock] = []
        let source = attr.string as NSString
        var blockID = 0
        func emit(_ kind: MarkdownBlock.Kind, _ inlines: [MarkdownInline], _ raw: String) {
            // 表格内容在 headers/rows 中，分隔线无正文；两者允许空 raw。
            var allowsEmpty = kind == .thematicBreak
            if case .table = kind { allowsEmpty = true }
            guard !raw.isEmpty || allowsEmpty else { return }
            result.append(MarkdownBlock(id: blockID, kind: kind, inlines: inlines, raw: raw))
            blockID += 1
        }

        // 同一块（段落／标题／引用／列表项／表格／代码）的相邻 run 按 identity 聚合。
        var paraKey: Int?
        var paraKind: MarkdownBlock.Kind = .paragraph
        var paraInlines: [MarkdownInline] = []
        var paraRaw = ""
        func flushPara() {
            guard paraKey != nil else { return }
            emit(paraKind, paraInlines, paraRaw)
            paraKey = nil; paraInlines = []; paraRaw = ""
        }

        var itemKey: Int?
        var itemKind: MarkdownBlock.Kind = .paragraph
        var itemInlines: [MarkdownInline] = []
        var itemRaw = ""
        func flushItem() {
            guard itemKey != nil else { return }
            emit(itemKind, itemInlines, itemRaw)
            itemKey = nil; itemInlines = []; itemRaw = ""
        }

        var tableKey: Int?
        var rowKey: Int?
        var cellKey: Int?
        var tableHeaders: [[MarkdownInline]] = []
        var tableRows: [[[MarkdownInline]]] = []
        var currentRow: [[MarkdownInline]] = []
        var currentCell: [MarkdownInline] = []
        var inHeader = false
        func flushCell() {
            guard cellKey != nil else { return }
            currentRow.append(currentCell)
            cellKey = nil; currentCell = []
        }
        func flushRow() {
            flushCell()
            guard rowKey != nil else { return }
            if inHeader { tableHeaders = currentRow } else { tableRows.append(currentRow) }
            rowKey = nil; currentRow = []
        }
        func flushTable() {
            flushRow()
            guard tableKey != nil else { return }
            emit(.table(headers: tableHeaders, rows: tableRows), [], "")
            tableKey = nil; tableHeaders = []; tableRows = []
        }

        var codeKey: Int?
        var codeLanguage: String?
        var codeText = ""
        func flushCode() {
            guard codeKey != nil else { return }
            emit(.code(language: codeLanguage), [], codeText)
            codeKey = nil; codeLanguage = nil; codeText = ""
        }

        attr.enumerateAttributes(in: NSRange(location: 0, length: attr.length), options: []) { attrs, range, _ in
            let raw = source.substring(with: range)
            // 块意图是 ObjC 对象，经 AttributedString 桥接读取 Swift 类型化结构；
            // 行内样式与自定义键仍用原始字符串键（跨 SDK 版本稳定）。
            let components = AttributedString(attr.attributedSubstring(from: range))
                .runs.first?.foundation.presentationIntent?.components ?? []
            let inlineMask = (attrs[NSAttributedString.Key("NSInlinePresentationIntent")] as? NSNumber)?.intValue ?? 0
            let link = (attrs[.link] as? URL)?.absoluteString ?? (attrs[.link] as? String)
            let imageURL = (attrs[NSAttributedString.Key("NSImageURL")] as? URL)?.absoluteString
                ?? attrs[NSAttributedString.Key("NSImageURL")] as? String

            func first(_ match: (PresentationIntent.Kind) -> Bool) -> PresentationIntent.IntentType? {
                components.first(where: { match($0.kind) })
            }
            func has(_ match: (PresentationIntent.Kind) -> Bool) -> Bool {
                components.contains(where: { match($0.kind) })
            }
            func inlines() -> [MarkdownInline] {
                let style: MarkdownInline.Style
                if let link { style = .link(link) }
                else if inlineMask & 4 != 0 { style = .code }
                else if inlineMask & 32 != 0 { style = .strikethrough }
                else if inlineMask & 2 != 0 && inlineMask & 1 != 0 { style = .boldItalic }
                else if inlineMask & 2 != 0 { style = .bold }
                else if inlineMask & 1 != 0 { style = .italic }
                else { style = .plain }
                return [MarkdownInline(text: raw, style: style)]
            }

            // 代码块
            if let code = first({ if case .codeBlock = $0 { return true }; return false }) {
                flushPara(); flushItem(); flushTable()
                if codeKey != code.identity {
                    flushCode()
                    codeKey = code.identity
                    if case let .codeBlock(hint) = code.kind { codeLanguage = hint }
                }
                codeText += raw
                return
            }
            flushCode()

            // 表格
            if let cell = first({ if case .tableCell = $0 { return true }; return false }),
               let table = first({ if case .table = $0 { return true }; return false }) {
                flushPara(); flushItem()
                if tableKey != table.identity { flushTable(); tableKey = table.identity }
                let row = first({
                    if case .tableRow = $0 { return true }
                    if case .tableHeaderRow = $0 { return true }
                    return false
                })
                let headerNow = has({ if case .tableHeaderRow = $0 { return true }; return false })
                if rowKey != row?.identity || inHeader != headerNow { flushRow(); rowKey = row?.identity; inHeader = headerNow }
                if cellKey != cell.identity { flushCell(); cellKey = cell.identity }
                currentCell.append(contentsOf: inlines())
                return
            }
            flushTable()

            // 分隔线
            if has({ if case .thematicBreak = $0 { return true }; return false }) {
                flushPara(); flushItem()
                emit(.thematicBreak, [], raw)
                return
            }

            // 图片（保留替代文字；远程引用不发起网络请求）
            if let imageURL {
                flushPara(); flushItem()
                emit(.image(url: imageURL, alt: raw), [], raw)
                return
            }

            // 列表项
            if let item = first({ if case .listItem = $0 { return true }; return false }) {
                flushPara()
                var ordinal = 0
                if case let .listItem(value) = item.kind { ordinal = value }
                let ordered = has({ if case .orderedList = $0 { return true }; return false })
                let depth = components.filter({
                    if case .orderedList = $0.kind { return true }
                    if case .unorderedList = $0.kind { return true }
                    return false
                }).count
                let delimiter = (attrs[NSAttributedString.Key("NSListItemDelimiter")] as? String) ?? (ordered ? "." : "-")
                let kind = MarkdownBlock.Kind.listItem(ordered: ordered, ordinal: ordinal, delimiter: delimiter, indent: max(0, depth - 1))
                if itemKey != item.identity { flushItem(); itemKey = item.identity; itemKind = kind }
                itemInlines.append(contentsOf: inlines())
                itemRaw += raw
                return
            }
            flushItem()

            // 标题／引用／段落：按块 identity 合并行内 run
            var key: Int?
            var kind: MarkdownBlock.Kind = .paragraph
            if let header = first({ if case .header = $0 { return true }; return false }) {
                key = header.identity
                if case let .header(level) = header.kind { kind = .heading(level: level) }
            } else if has({ if case .blockQuote = $0 { return true }; return false }),
                      let para = first({ if case .paragraph = $0 { return true }; return false }) {
                key = para.identity
                kind = .blockQuote
            } else if let para = first({ if case .paragraph = $0 { return true }; return false }) {
                key = para.identity
            }
            if let key {
                if paraKey != key { flushPara(); paraKey = key; paraKind = kind }
                paraInlines.append(contentsOf: inlines())
                paraRaw += raw
            } else {
                flushPara()
                emit(.paragraph, inlines(), raw)
            }
        }
        flushCode(); flushTable(); flushItem(); flushPara()
        return result
    }
}

/// 渲染后的 Markdown 文档视图：按暖灰设计语言做阅读排版——
/// 限定阅读宽度、标题层级、舒适行距、代码块语言栏与复制、表格斑马纹、引用底色块。
struct MarkdownDocumentView: View {
    let text: String
    let palette: AppPalette
    let codePalette: CodePalette
    /// 相对图片的解析基准（工作副本文件所在目录或历史快照目录）；越界路径不读取。
    let baseURL: URL?
    @State private var blocks: [MarkdownBlock] = []
    @State private var parsedText: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(blocks) { block in
                blockView(block)
            }
        }
        .frame(maxWidth: 800, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
        .task(id: text) {
            guard parsedText != text else { return }
            let source = text
            let parsed = await Task.detached(priority: .userInitiated) {
                MarkdownDocumentParser.blocks(in: source)
            }.value
            guard !Task.isCancelled else { return }
            blocks = parsed
            parsedText = source
        }
    }

    @ViewBuilder
    private func blockView(_ block: MarkdownBlock) -> some View {
        switch block.kind {
        case let .heading(level):
            VStack(alignment: .leading, spacing: 7) {
                inlineText(block.inlines, size: headingSize(level), weight: level <= 2 ? .bold : .semibold)
                    .lineSpacing(3)
                if level <= 2 {
                    Divider().overlay(palette.border.opacity(0.55))
                }
            }
            .padding(.top, level == 1 ? 14 : 10)
            .padding(.bottom, 8)
        case .paragraph:
            inlineText(block.inlines, size: 15)
                .lineSpacing(5)
                .padding(.bottom, 12)
        case let .listItem(ordered, ordinal, delimiter, indent):
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                Text(ordered ? "\(ordinal)\(delimiter)" : "•")
                    .font(.system(size: 15, weight: ordered ? .medium : .regular))
                    .foregroundStyle(ordered ? palette.secondaryText : palette.accent.opacity(0.75))
                    .frame(minWidth: 22, alignment: .trailing)
                inlineText(block.inlines, size: 15)
                    .lineSpacing(4)
            }
            .padding(.leading, CGFloat(indent) * 22)
            .padding(.bottom, 6)
        case .blockQuote:
            HStack(alignment: .top, spacing: 11) {
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(palette.accent.opacity(0.5))
                    .frame(width: 3)
                inlineText(block.inlines, size: 14.5)
                    .lineSpacing(4)
                    .foregroundStyle(palette.secondaryText)
            }
            .padding(.horizontal, 13).padding(.vertical, 11)
            .background(palette.text.opacity(0.035), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .padding(.bottom, 12)
        case let .code(language):
            MarkdownCodeBlockView(code: block.raw, language: language, palette: codePalette)
                .padding(.bottom, 14)
        case let .table(headers, rows):
            tableView(headers: headers, rows: rows)
                .padding(.bottom, 14)
        case .thematicBreak:
            Divider().overlay(palette.border.opacity(0.7))
                .padding(.vertical, 16)
        case let .image(url, alt):
            MarkdownImageView(reference: url, alt: alt, baseURL: baseURL, palette: palette)
                .padding(.bottom, 12)
        }
    }

    private func headingSize(_ level: Int) -> CGFloat {
        switch level { case 1: 26; case 2: 21; case 3: 17; case 4: 15; case 5: 14; default: 13 }
    }

    private func inlineText(_ inlines: [MarkdownInline], size: CGFloat, weight: Font.Weight? = nil) -> Text {
        var result = AttributedString()
        for inline in inlines {
            var part = AttributedString(inline.text)
            part.font = .system(size: size, weight: weight ?? .regular)
            part.foregroundColor = palette.text
            switch inline.style {
            case .plain: break
            case .bold: part.inlinePresentationIntent = .stronglyEmphasized
            case .italic: part.inlinePresentationIntent = .emphasized
            case .boldItalic: part.inlinePresentationIntent = [.stronglyEmphasized, .emphasized]
            case .code:
                part.font = .system(size: size - 1.5, design: .monospaced)
                part.inlinePresentationIntent = .code
                part.backgroundColor = palette.text.opacity(0.07)
            case .strikethrough:
                part.strikethroughStyle = .single
                part.foregroundColor = palette.secondaryText
            case let .link(url):
                part.foregroundColor = palette.accent
                part.underlineStyle = .single
                if let target = URL(string: url) { part.link = target }
            }
            result += part
        }
        return Text(result)
    }

    private func tableView(headers: [[MarkdownInline]], rows: [[[MarkdownInline]]]) -> some View {
        ScrollView(.horizontal) {
            Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 0) {
                if !headers.isEmpty {
                    GridRow {
                        ForEach(Array(headers.enumerated()), id: \.offset) { _, cell in
                            inlineText(cell, size: 13, weight: .semibold)
                                .padding(.horizontal, 13).padding(.vertical, 9)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .background(palette.text.opacity(0.05))
                    Divider().overlay(palette.border.opacity(0.6))
                }
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    GridRow {
                        ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                            inlineText(cell, size: 13.5)
                                .lineSpacing(2)
                                .padding(.horizontal, 13).padding(.vertical, 8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .background(index % 2 == 1 ? palette.text.opacity(0.022) : .clear)
                    if index < rows.count - 1 {
                        Divider().overlay(palette.border.opacity(0.35))
                    }
                }
            }
        }
        .background(palette.surface.opacity(0.65), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(palette.border.opacity(0.65), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

/// 代码块：语言标签栏 + 复制入口，代码配色独立于应用主题。
private struct MarkdownCodeBlockView: View {
    let code: String
    let language: String?
    let palette: CodePalette
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 7) {
                Image(systemName: "chevron.left.forwardslash.chevron.right")
                    .font(.system(size: 9.5, weight: .medium))
                Text(language?.isEmpty == false ? language! : "代码")
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                Spacer()
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(code, forType: .string)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
                } label: {
                    Label(copied ? "已复制" : "复制", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 10.5, weight: .medium))
                        .frame(height: 22)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("复制代码")
            }
            .foregroundStyle(palette.secondary)
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(palette.secondary.opacity(0.08))
            ScrollView(.horizontal) {
                Text(code)
                    .font(.system(size: 13, design: .monospaced))
                    .lineSpacing(4)
                    .foregroundStyle(palette.foreground)
                    .textSelection(.enabled)
                    .padding(12)
            }
        }
        .background(palette.background, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(palette.selection.opacity(0.62), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

/// 只读取基准目录内的相对图片；远程与越界引用显示替代文字，不发起网络请求。
private struct MarkdownImageView: View {
    let reference: String
    let alt: String
    let baseURL: URL?
    let palette: AppPalette
    @State private var image: NSImage?
    @State private var failed = false

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: 360, alignment: .leading)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(palette.border.opacity(0.5), lineWidth: 1))
            } else if failed || resolvedURL == nil {
                Label(alt.isEmpty ? reference : alt, systemImage: "photo")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.secondaryText)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(palette.text.opacity(0.05), in: RoundedRectangle(cornerRadius: 6))
            } else {
                ProgressView().controlSize(.small)
            }
        }
        .task(id: reference) {
            image = nil; failed = false
            guard let url = resolvedURL else { return }
            do {
                let data = try await Task.detached(priority: .utility) { try Data(contentsOf: url) }.value
                guard !Task.isCancelled else { return }
                if let decoded = NSImage(data: data) { image = decoded } else { failed = true }
            } catch {
                guard !Task.isCancelled else { return }
                failed = true
            }
        }
    }

    private var resolvedURL: URL? {
        guard let baseURL, !reference.contains("://") else { return nil }
        let candidate = baseURL.appendingPathComponent(reference).standardizedFileURL
        let base = baseURL.standardizedFileURL
        guard candidate.path == base.path || candidate.path.hasPrefix(base.path + "/") else { return nil }
        return candidate
    }
}
