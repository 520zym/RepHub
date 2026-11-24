import Testing
@testable import RepHubUI

@Suite("Markdown 文档解析")
struct MarkdownDocumentParserTests {
    @Test("标题级别与行内样式合并到同一段落")
    func headingAndMergedParagraph() throws {
        let blocks = MarkdownDocumentParser.blocks(in: "# 标题\n\n普通 **加粗** 与 `代码` 同段。")
        #expect(blocks.count == 2)
        guard case let .heading(level) = blocks[0].kind else { Issue.record("首块应为标题"); return }
        #expect(level == 1)
        guard case .paragraph = blocks[1].kind else { Issue.record("次块应为合并段落"); return }
        #expect(blocks[1].inlines.contains(MarkdownInline(text: "加粗", style: .bold)))
        #expect(blocks[1].inlines.contains(MarkdownInline(text: "代码", style: .code)))
    }

    @Test("有序与无序清单保留序号和分隔符")
    func listsKeepOrderAndDelimiter() throws {
        let blocks = MarkdownDocumentParser.blocks(in: "1. 一\n2. 二\n\n- 甲\n- 乙")
        let items = blocks.compactMap { block -> (Bool, Int, String)? in
            guard case let .listItem(ordered, ordinal, delimiter, _) = block.kind else { return nil }
            return (ordered, ordinal, delimiter)
        }
        #expect(items.count == 4)
        #expect(items[0] == (true, 1, "."))
        #expect(items[1] == (true, 2, "."))
        #expect(items[2] == (false, 1, "-"))
    }

    @Test("GFM 表格解析表头与数据行")
    func tableHeadersAndRows() throws {
        let blocks = MarkdownDocumentParser.blocks(in: "| a | b |\n|---|---|\n| 1 | 2 |")
        guard case let .table(headers, rows) = blocks.first?.kind else { Issue.record("应解析为表格"); return }
        #expect(headers.count == 2)
        #expect(headers[0].first?.text == "a")
        #expect(rows.count == 1)
        #expect(rows[0].count == 2)
        #expect(rows[0][1].first?.text == "2")
    }

    @Test("代码块保留语言与原文")
    func codeBlockLanguage() throws {
        let blocks = MarkdownDocumentParser.blocks(in: "```swift\nlet x = 1\n```")
        guard case let .code(language) = blocks.first?.kind else { Issue.record("应解析为代码块"); return }
        #expect(language == "swift")
        #expect(blocks.first?.raw.contains("let x = 1") == true)
    }

    @Test("引用、分隔线与图片")
    func quoteBreakAndImage() throws {
        let blocks = MarkdownDocumentParser.blocks(in: "> 引用文字\n\n---\n\n![替代文字](pic.png)")
        #expect(blocks.contains { if case .blockQuote = $0.kind { return true }; return false })
        #expect(blocks.contains { $0.kind == .thematicBreak })
        #expect(blocks.contains { $0.kind == .image(url: "pic.png", alt: "替代文字") })
    }

    @Test("链接保留目标地址")
    func linkKeepsTarget() throws {
        let blocks = MarkdownDocumentParser.blocks(in: "访问 [站点](https://example.com) 查看。")
        let links = blocks.flatMap(\.inlines).compactMap { inline -> String? in
            guard case let .link(target) = inline.style else { return nil }
            return target
        }
        #expect(links == ["https://example.com"])
    }
}
