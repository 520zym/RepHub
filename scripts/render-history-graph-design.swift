import SwiftUI
import AppKit

// RepHub 提交图设计稿渲染器。
// 用法：swiftc -O scripts/render-history-graph-design.swift -o /tmp/render-graph-design //        -framework SwiftUI -framework AppKit
//      /tmp/render-graph-design docs/design/history-graph-2026-11-23
// 该脚本只生成本地设计图，不读取仓库、不执行 Git 写操作。

// MARK: - Color

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

struct Theme {
    let background: Color
    let surface: Color
    let sidebar: Color
    let text: Color
    let secondary: Color
    let border: Color
    let accent: Color
    let selection: Color
    let added: Color
    let removed: Color
    let lanes: [Color]
    let isDark: Bool

    static let light = Theme(
        background: Color(hex: 0xF1F1EF),
        surface: Color(hex: 0xFDFDFB),
        sidebar: Color(hex: 0xF8F8F4),
        text: Color(hex: 0x252724),
        secondary: Color(hex: 0x6B716C),
        border: Color(hex: 0xE0E1DD),
        accent: Color(hex: 0x237D61),
        selection: Color(hex: 0xE4EFE9),
        added: Color(hex: 0x008750),
        removed: Color(hex: 0xCD4449),
        lanes: [Color(hex: 0x2C8266), Color(hex: 0x7A6CA6), Color(hex: 0x4E7292),
                Color(hex: 0xA46850), Color(hex: 0x8B5C7A), Color(hex: 0x6C754B)],
        isDark: false
    )

    static let dark = Theme(
        background: Color(hex: 0x1C1E1D),
        surface: Color(hex: 0x282B28),
        sidebar: Color(hex: 0x232623),
        text: Color(hex: 0xECEEE9),
        secondary: Color(hex: 0xA7AEA8),
        border: Color(hex: 0x3A3E3A),
        accent: Color(hex: 0x4FAF8C),
        selection: Color(hex: 0x2F3B34),
        added: Color(hex: 0x3FA878),
        removed: Color(hex: 0xD96A6A),
        lanes: [Color(hex: 0x5FB695), Color(hex: 0xA99BD1), Color(hex: 0x7EA6C4),
                Color(hex: 0xCE9479), Color(hex: 0xC08AA8), Color(hex: 0xA3AE7C)],
        isDark: true
    )
}

// MARK: - Data

struct MockRef {
    let name: String
    let isTag: Bool
}

struct MockCommit {
    let id: String
    let parents: [String]
    let subject: String
    let author: String
    let time: String
    let hash: String
    let refs: [MockRef]
    let pendingPush: Bool
}

let commits: [MockCommit] = [
    MockCommit(id: "h", parents: ["a1"], subject: "fix: 优化请求超时与连接释放", author: "zym", time: "今天 10:42", hash: "4a72d9c",
               refs: [MockRef(name: "hotfix/request-timeout", isTag: false)], pendingPush: true),
    MockCommit(id: "a1", parents: ["m"], subject: "feat: 增加请求超时配置", author: "zym", time: "今天 09:18", hash: "813bc2a",
               refs: [MockRef(name: "main", isTag: false), MockRef(name: "origin/main", isTag: false)], pendingPush: false),
    MockCommit(id: "r1", parents: ["r2"], subject: "feat: 预置发布校验清单", author: "chen", time: "昨天 16:30", hash: "77bc030",
               refs: [MockRef(name: "release/1.4", isTag: false)], pendingPush: false),
    MockCommit(id: "r2", parents: ["a5"], subject: "test: 补充发布前冒烟用例", author: "li", time: "昨天 14:18", hash: "e638102",
               refs: [], pendingPush: false),
    MockCommit(id: "m", parents: ["a2", "f1"], subject: "Merge branch 'feature/http-client'", author: "chen", time: "昨天 11:02", hash: "3f8d01e",
               refs: [], pendingPush: false),
    MockCommit(id: "f1", parents: ["f2"], subject: "feat: 支持 HTTP/2 多路复用", author: "li", time: "10月21日", hash: "9ad2381",
               refs: [MockRef(name: "feature/http-client", isTag: false)], pendingPush: false),
    MockCommit(id: "a2", parents: ["a3"], subject: "fix: 修复连接复用异常", author: "zym", time: "10月21日", hash: "4d0b9e1",
               refs: [], pendingPush: false),
    MockCommit(id: "f2", parents: ["a3"], subject: "refactor: 拆分请求构建流程", author: "chen", time: "10月20日", hash: "09cf301",
               refs: [], pendingPush: false),
    MockCommit(id: "a3", parents: ["a4"], subject: "docs: 更新本地开发说明", author: "zym", time: "10月20日", hash: "5c2e117",
               refs: [], pendingPush: false),
    MockCommit(id: "a4", parents: ["a5"], subject: "chore: 调整日志级别", author: "li", time: "10月19日", hash: "1b8e442",
               refs: [MockRef(name: "v1.3.0", isTag: true)], pendingPush: false),
    MockCommit(id: "a5", parents: ["a6"], subject: "build: 升级网络依赖", author: "chen", time: "10月18日", hash: "c70a915",
               refs: [], pendingPush: false),
    MockCommit(id: "a6", parents: ["a7"], subject: "style: 统一错误提示文案", author: "li", time: "10月17日", hash: "a21d0f4",
               refs: [], pendingPush: false),
    MockCommit(id: "a7", parents: ["a8"], subject: "test: 补充重试策略用例", author: "chen", time: "10月16日", hash: "6e3b8c2",
               refs: [], pendingPush: false),
    MockCommit(id: "a8", parents: ["a9"], subject: "feat: 增加代理配置项", author: "zym", time: "10月15日", hash: "d95f207",
               refs: [MockRef(name: "v1.2.0", isTag: true)], pendingPush: false),
    MockCommit(id: "a9", parents: ["a10"], subject: "docs: 更新发布说明", author: "li", time: "10月14日", hash: "8c14e6a",
               refs: [], pendingPush: false),
    MockCommit(id: "a10", parents: [], subject: "chore: 清理未使用导入", author: "chen", time: "10月13日", hash: "f02b7d9",
               refs: [], pendingPush: false)
]

// MARK: - Layout

struct Lane {
    let id: String
    let color: Int
}

struct GraphRow {
    let currentLane: Int
    let incomingLaneCount: Int
    let parentLanes: [Int]
    let parentColors: [Int]
    let passThrough: [(source: Int, target: Int, color: Int)]
    let laneCount: Int
    let hasIncomingCurrent: Bool
    let currentColor: Int
    let incomingColor: Int
    let isMerge: Bool
    let isHead: Bool
}

enum GraphLayout {
    static func rows(for commits: [MockCommit]) -> [GraphRow] {
        var lanes: [Lane] = []
        var lastColor = -1
        var rows: [GraphRow] = []

        // 主开发线：从 HEAD 沿第一父提交一直向下。主干节点始终用 0 号翡翠色，
        // 避免并行分支先占用某个共享祖先时把主干“染”成别的颜色。
        var trunk: Set<String> = []
        var cursor = commits.first?.id
        var visited: Set<String> = []
        while let id = cursor, !visited.contains(id) {
            visited.insert(id)
            trunk.insert(id)
            guard let commit = commits.first(where: { $0.id == id }) else { break }
            cursor = commit.parents.first
        }

        func nextColor(avoiding used: [Int]) -> Int {
            for step in 1...6 {
                let candidate = (lastColor + step) % 6
                if !used.contains(candidate) { lastColor = candidate; return candidate }
            }
            lastColor = (lastColor + 1) % 6
            return lastColor
        }

        for commit in commits {
            let isTrunk = trunk.contains(commit.id)
            if lanes.contains(where: { $0.id == commit.id }) {
                // 该提交已经被上方的父边预定，保持原轨道。
            } else {
                let color = isTrunk ? 0 : nextColor(avoiding: lanes.map(\.color))
                lanes.append(Lane(id: commit.id, color: color))
            }
            let currentLane = lanes.firstIndex(where: { $0.id == commit.id }) ?? 0
            let incoming = lanes
            let laneColor = incoming[currentLane].color
            let incomingColor = laneColor

            var next = incoming
            next.remove(at: currentLane)
            var insertAt = currentLane
            var parentLanes: [Int] = []
            var parentColors: [Int] = []

            for (parentIndex, parent) in commit.parents.enumerated() {
                let parentIsTrunk = trunk.contains(parent)
                if let existing = next.firstIndex(where: { $0.id == parent }) {
                    if isTrunk && parentIsTrunk && parentIndex == 0 {
                        next[existing] = Lane(id: parent, color: 0)
                    }
                    parentLanes.append(existing)
                    parentColors.append(isTrunk ? 0 : (parentIsTrunk ? laneColor : next[existing].color))
                } else {
                    let color: Int
                    if isTrunk {
                        color = parentIndex == 0 ? 0 : nextColor(avoiding: next.map(\.color))
                    } else if parentIsTrunk {
                        // 侧分支一直保持自己的颜色，直到汇入主干节点。
                        color = laneColor
                    } else {
                        color = parentIndex == 0 ? laneColor : nextColor(avoiding: next.map(\.color))
                    }
                    let target = min(insertAt, next.count)
                    next.insert(Lane(id: parent, color: color), at: target)
                    parentLanes.append(target)
                    parentColors.append(isTrunk ? 0 : (parentIsTrunk ? laneColor : color))
                    insertAt = target + 1
                }
            }

            let passThrough: [(source: Int, target: Int, color: Int)] = incoming.enumerated().compactMap { index, lane in
                guard lane.id != commit.id,
                      let target = next.firstIndex(where: { $0.id == lane.id }) else { return nil }
                return (source: index, target: target, color: lane.color)
            }

            rows.append(GraphRow(
                currentLane: currentLane,
                incomingLaneCount: incoming.count,
                parentLanes: parentLanes,
                parentColors: parentColors,
                passThrough: passThrough,
                laneCount: max(incoming.count, next.count),
                hasIncomingCurrent: lanes.contains(where: { $0.id == commit.id }),
                currentColor: isTrunk ? 0 : laneColor,
                incomingColor: incomingColor,
                isMerge: commit.parents.count > 1,
                isHead: commit.id == commits.first?.id
            ))
            lanes = next
        }
        return rows
    }
}

// MARK: - Small views

struct Txt: View {
    let text: String
    var size: CGFloat = 13
    var weight: Font.Weight = .regular
    var color: Color
    var width: CGFloat? = nil
    var lineLimit: Int? = 1
    var mono: Bool = false
    var lineSpacing: CGFloat = 0
    var align: TextAlignment = .leading

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: weight, design: mono ? .monospaced : .default))
            .foregroundStyle(color)
            .lineSpacing(lineSpacing)
            .multilineTextAlignment(align)
            .lineLimit(lineLimit)
            .frame(width: width, alignment: align == .leading ? .leading : (align == .center ? .center : .trailing))
    }
}

struct RefChip: View {
    let ref: MockRef
    let theme: Theme

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: ref.isTag ? "tag" : "arrow.triangle.branch")
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundStyle(ref.isTag ? theme.secondary : theme.accent)
            Text(ref.name)
                .font(.system(size: 10.5, weight: .medium))
                .lineLimit(1)
                .foregroundStyle(ref.isTag ? theme.secondary : theme.text)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(theme.text.opacity(ref.isTag ? 0.045 : 0.055),
                    in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}

struct PendingBadge: View {
    let theme: Theme
    var body: some View {
        HStack(spacing: 2.5) {
            Image(systemName: "arrow.up")
                .font(.system(size: 7.5, weight: .bold))
            Text("待推送").font(.system(size: 9.5, weight: .medium))
        }
        .foregroundStyle(theme.accent)
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(theme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
    }
}

struct CardBackground: View {
    let theme: Theme
    var body: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(theme.surface)
    }
}

struct IconBox: View {
    let system: String
    let theme: Theme
    var size: CGFloat = 30
    var body: some View {
        Image(systemName: system)
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(theme.secondary)
            .frame(width: size, height: size)
            .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

// MARK: - Graph

struct GraphMetrics {
    var laneSpacing: CGFloat = 12
    var inset: CGFloat = 14
    var nodeRadius: CGFloat = 4.2
    var mergeRadius: CGFloat = 4.5
    var haloRadius: CGFloat = 7.0
    var gutterWidth: CGFloat = 52

    func x(_ lane: Int) -> CGFloat { inset + CGFloat(lane) * laneSpacing }
}

struct GraphGutter: View {
    let rows: [GraphRow]
    let theme: Theme
    let rowHeight: CGFloat
    let selectedRow: Int
    var metrics: GraphMetrics = GraphMetrics()

    var body: some View {
        Canvas { context, size in
            func laneColor(_ index: Int) -> Color { theme.lanes[index % theme.lanes.count] }
            func top(_ row: Int) -> CGFloat { CGFloat(row) * rowHeight }
            func center(_ row: Int) -> CGFloat { top(row) + rowHeight / 2 }

            func edge(_ from: CGPoint, _ to: CGPoint, color: Color, opacity: Double, width: CGFloat) {
                var path = Path()
                if abs(from.x - to.x) < 0.2 {
                    path.move(to: from)
                    path.addLine(to: to)
                } else {
                    let middle = (to.y - from.y) * 0.5
                    path.move(to: from)
                    path.addCurve(to: to,
                                  control1: CGPoint(x: from.x, y: from.y + middle),
                                  control2: CGPoint(x: to.x, y: to.y - middle))
                }
                context.stroke(path, with: .color(color.opacity(opacity)),
                               style: StrokeStyle(lineWidth: width, lineCap: .round))
            }

            for (index, row) in rows.enumerated() {
                let isFocus = index == selectedRow
                let passOpacity = theme.isDark ? 0.42 : 0.38
                let edgeOpacity = theme.isDark ? 0.58 : 0.52
                let focusBoost: Double = isFocus ? 0.20 : 0

                for lane in row.passThrough {
                    edge(CGPoint(x: metrics.x(lane.source), y: top(index)),
                         CGPoint(x: metrics.x(lane.target), y: top(index + 1)),
                         color: laneColor(lane.color),
                         opacity: passOpacity + focusBoost,
                         width: isFocus ? 1.8 : 1.5)
                }
                if row.hasIncomingCurrent {
                    edge(CGPoint(x: metrics.x(row.currentLane), y: top(index)),
                         CGPoint(x: metrics.x(row.currentLane), y: center(index)),
                         color: laneColor(row.incomingColor),
                         opacity: edgeOpacity + focusBoost,
                         width: isFocus ? 2.0 : 1.7)
                }
                for (offset, lane) in row.parentLanes.enumerated() {
                    edge(CGPoint(x: metrics.x(row.currentLane), y: center(index)),
                         CGPoint(x: metrics.x(lane), y: top(index + 1)),
                         color: laneColor(row.parentColors[offset]),
                         opacity: edgeOpacity + focusBoost,
                         width: isFocus ? 2.0 : 1.6)
                }

                let x = metrics.x(row.currentLane)
                let y = center(index)
                let color = laneColor(row.currentColor)
                context.fill(Path(ellipseIn: CGRect(x: x - metrics.haloRadius, y: y - metrics.haloRadius,
                                                    width: metrics.haloRadius * 2, height: metrics.haloRadius * 2)),
                             with: .color(isFocus ? theme.selection : theme.surface))
                if row.isHead {
                    let radius = metrics.haloRadius + 1.4
                    context.stroke(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                                   with: .color(color.opacity(0.30)),
                                   style: StrokeStyle(lineWidth: 2))
                } else if isFocus {
                    let radius = metrics.haloRadius + 0.6
                    context.stroke(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                                   with: .color(color.opacity(0.28)),
                                   style: StrokeStyle(lineWidth: 1.5))
                }
                if row.isMerge {
                    context.fill(Path(ellipseIn: CGRect(x: x - metrics.mergeRadius, y: y - metrics.mergeRadius,
                                                        width: metrics.mergeRadius * 2, height: metrics.mergeRadius * 2)),
                                 with: .color(theme.surface))
                    context.stroke(Path(ellipseIn: CGRect(x: x - metrics.mergeRadius, y: y - metrics.mergeRadius,
                                                          width: metrics.mergeRadius * 2, height: metrics.mergeRadius * 2)),
                                   with: .color(color), style: StrokeStyle(lineWidth: 2.0))
                } else {
                    context.fill(Path(ellipseIn: CGRect(x: x - metrics.nodeRadius, y: y - metrics.nodeRadius,
                                                        width: metrics.nodeRadius * 2, height: metrics.nodeRadius * 2)),
                                 with: .color(color))
                }
            }
        }
        .frame(width: metrics.gutterWidth, height: rowHeight * CGFloat(rows.count))
    }
}

// MARK: - History list

struct HistoryRowView: View {
    let commit: MockCommit
    let index: Int
    let theme: Theme
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Txt(text: commit.subject, size: 14, weight: .semibold, color: theme.text,
                        width: nil, lineLimit: 1)
                    if commit.pendingPush { PendingBadge(theme: theme) }
                }
                HStack(spacing: 5) {
                    ForEach(Array(commit.refs.prefix(2).enumerated()), id: \.offset) { _, ref in
                        RefChip(ref: ref, theme: theme)
                    }
                    Txt(text: commit.author, size: 11, color: theme.secondary)
                    Txt(text: "·", size: 11, color: theme.secondary.opacity(0.6))
                    Txt(text: commit.time, size: 11, color: theme.secondary)
                    Txt(text: "·", size: 11, color: theme.secondary.opacity(0.6))
                    Txt(text: commit.hash, size: 10.5, color: theme.secondary.opacity(0.9), mono: true)
                }
                .frame(height: 18)
            }
            .frame(width: width - 90, alignment: .leading)
            .offset(x: 76, y: 15)
        }
        .frame(width: width, height: 76, alignment: .topLeading)
    }
}

struct HistoryCard: View {
    let theme: Theme
    let graphRows: [GraphRow]
    let selectedRow: Int
    let height: CGFloat
    let width: CGFloat = 408

    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)

            Txt(text: "提交历史", size: 22, weight: .semibold, color: theme.text)
                .offset(x: 20, y: 17)

            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(theme.accent)
                    Txt(text: "Git", size: 12, weight: .medium, color: theme.secondary)
                }
                .frame(width: 48, height: 27, alignment: .leading)

                HStack(spacing: 5) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(theme.secondary)
                    Txt(text: "所有分支", size: 12, weight: .medium, color: theme.secondary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(theme.secondary)
                }
                .padding(.horizontal, 8)
                .frame(height: 27)
                .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                Spacer(minLength: 0)
                IconBox(system: "text.magnifyingglass", theme: theme, size: 27)
                IconBox(system: "doc.text.magnifyingglass", theme: theme, size: 27)
            }
            .frame(width: width - 40, height: 27)
            .offset(x: 20, y: 56)

            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(theme.secondary)
                    Txt(text: "搜索已加载的提交、作者、版本号…", size: 11.5, color: theme.secondary.opacity(0.9))
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 9)
                .frame(width: 328, height: 30)
                .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                IconBox(system: "line.3.horizontal.decrease", theme: theme, size: 30)
            }
            .offset(x: 20, y: 91)

            HStack(spacing: 5) {
                Image(systemName: "arrow.up.circle")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(theme.accent.opacity(0.85))
                Txt(text: "基于已获取的 origin/main · 1 条待推送", size: 10.5, color: theme.secondary)
                Spacer(minLength: 0)
            }
            .frame(width: width - 40, height: 16)
            .offset(x: 20, y: 127)

            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(theme.selection)
                .frame(width: width - 12, height: 70)
                .offset(x: 6, y: 153)

            GraphGutter(rows: graphRows, theme: theme, rowHeight: 76, selectedRow: selectedRow)
                .offset(x: 14, y: 150)

            ForEach(Array(commits.prefix(9).enumerated()), id: \.element.id) { index, commit in
                HistoryRowView(commit: commit, index: index, theme: theme, width: width)
                    .offset(y: 150 + CGFloat(index) * 76)
            }

            HStack(spacing: 8) {
                Txt(text: "已加载 150 条 · 当前显示 9 条", size: 10.5, color: theme.secondary)
                Spacer(minLength: 0)
                Txt(text: "加载更早的提交", size: 10.5, weight: .medium, color: theme.accent)
            }
            .frame(width: width - 40, height: 20)
            .offset(x: 20, y: height - 32)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Reader

struct SummaryCard: View {
    let theme: Theme
    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)
            Txt(text: "fix: 优化请求超时与连接释放", size: 20, weight: .semibold, color: theme.text,
                width: 544, lineLimit: 1)
                .offset(x: 20, y: 18)
            Txt(text: "4a72d9c · zym · 2026年11月23日 10:42", size: 11, color: theme.secondary, width: 544)
                .offset(x: 20, y: 50)
            HStack(spacing: 6) {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 8, weight: .bold))
                    Text("本地 · 待推送").font(.system(size: 10, weight: .medium))
                }
                .foregroundStyle(theme.accent)
                .padding(.horizontal, 6).frame(height: 20)
                .background(theme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 5, style: .continuous))

                HStack(spacing: 3) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 8.5, weight: .semibold))
                    Text("hotfix/request-timeout").font(.system(size: 10.5, weight: .medium))
                }
                .foregroundStyle(theme.text)
                .padding(.horizontal, 6).frame(height: 20)
                .background(theme.text.opacity(0.05), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                Spacer(minLength: 0)
            }
            .frame(width: 544)
            .offset(x: 20, y: 73)

            Txt(text: "提交说明", size: 11.5, weight: .medium, color: theme.secondary)
                .offset(x: 20, y: 111)

            Txt(text: "统一请求超时配置，避免不同调用入口使用不同的超时值。\n\n补充异常处理，并确保响应资源在请求完成后及时关闭；同时复用连接池，减少重复握手开销。",
                size: 14, color: theme.text, width: 544, lineLimit: 6, lineSpacing: 7)
                .offset(x: 20, y: 132)

            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Image(systemName: "doc.on.doc").font(.system(size: 9.5))
                    Text("复制说明").font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(theme.secondary)
                Spacer(minLength: 0)
                HStack(spacing: 4) {
                    Image(systemName: "sparkles").font(.system(size: 9.5))
                    Text("AI 审查").font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(theme.accent)
                HStack(spacing: 4) {
                    Image(systemName: "arrow.left.arrow.right").font(.system(size: 9.5))
                    Text("比较版本").font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(theme.secondary)
            }
            .frame(width: 544, height: 24)
            .offset(x: 20, y: 254)
        }
        .frame(width: 584, height: 304)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct FileRow: View {
    let name: String
    let status: String
    let added: Int
    let removed: Int
    let theme: Theme
    var selected: Bool = false
    var isFolder: Bool = false
    var depth: CGFloat = 0

    var body: some View {
        HStack(spacing: 7) {
            if isFolder {
                Image(systemName: "chevron.down").font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                Image(systemName: "folder").font(.system(size: 11))
                    .foregroundStyle(theme.accent.opacity(0.9))
            } else {
                Image(systemName: "doc.text").font(.system(size: 11))
                    .foregroundStyle(theme.secondary)
            }
            Text(name).font(.system(size: 12.5, weight: isFolder ? .medium : .regular))
                .foregroundStyle(isFolder ? theme.secondary : theme.text)
                .lineLimit(1)
            Spacer(minLength: 0)
            if !isFolder {
                Text(status)
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(status == "A" ? theme.added : theme.accent)
                    .frame(width: 12)
                Text("+\(added)").font(.system(size: 10, design: .monospaced)).foregroundStyle(theme.added)
                Text("−\(removed)").font(.system(size: 10, design: .monospaced)).foregroundStyle(theme.removed)
            }
        }
        .padding(.leading, 8 + depth)
        .padding(.trailing, 8)
        .frame(width: 324, height: 26, alignment: .leading)
        .background(selected ? theme.selection : .clear, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

struct FilesCard: View {
    let theme: Theme
    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)
            HStack(spacing: 7) {
                Txt(text: "变更的文件", size: 14, weight: .semibold, color: theme.text)
                Txt(text: "共 6 项", size: 11.5, color: theme.secondary)
                Spacer(minLength: 0)
                IconBox(system: "chevron.up", theme: theme, size: 22)
            }
            .frame(width: 324, height: 22)
            .offset(x: 20, y: 18)

            VStack(alignment: .leading, spacing: 1) {
                FileRow(name: "src / main / java / network", status: "M", added: 0, removed: 0, theme: theme, isFolder: true)
                FileRow(name: "HttpClient.java", status: "M", added: 38, removed: 12, theme: theme, selected: true, depth: 10)
                FileRow(name: "RequestOptions.java", status: "M", added: 12, removed: 4, theme: theme, depth: 10)
                FileRow(name: "ResponseHandler.java", status: "M", added: 8, removed: 6, theme: theme, depth: 10)
                FileRow(name: "application.yml", status: "M", added: 2, removed: 2, theme: theme, depth: 10)
                FileRow(name: "docs / 更新说明.md", status: "A", added: 9, removed: 0, theme: theme)
                FileRow(name: "README.md", status: "M", added: 1, removed: 1, theme: theme)
            }
            .offset(x: 20, y: 51)

            HStack(spacing: 6) {
                Text("6 个文件").font(.system(size: 10.5)).foregroundStyle(theme.secondary)
                Text("·").foregroundStyle(theme.secondary.opacity(0.6))
                Text("合计").font(.system(size: 10.5)).foregroundStyle(theme.secondary)
                Text("+70").font(.system(size: 10.5, design: .monospaced)).foregroundStyle(theme.added)
                Text("−25").font(.system(size: 10.5, design: .monospaced)).foregroundStyle(theme.removed)
                Spacer(minLength: 0)
            }
            .frame(width: 324)
            .offset(x: 20, y: 272)
        }
        .frame(width: 364, height: 304)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct CodeLine {
    let old: String
    let new: String
    let text: String
    let kind: String // "", "+", "-"
}

let codeLines: [CodeLine] = [
    CodeLine(old: "1", new: "1", text: "package com.example.network;", kind: ""),
    CodeLine(old: "2", new: "2", text: "", kind: ""),
    CodeLine(old: "3", new: "3", text: "import java.time.Duration;", kind: ""),
    CodeLine(old: "4", new: "4", text: "import java.util.Optional;", kind: ""),
    CodeLine(old: "5", new: "5", text: "", kind: ""),
    CodeLine(old: "6", new: "6", text: "public final class HttpClient {", kind: ""),
    CodeLine(old: "7", new: "7", text: "    private final RequestOptions options;", kind: ""),
    CodeLine(old: "8", new: "8", text: "", kind: ""),
    CodeLine(old: "9", new: "9", text: "    public HttpClient(RequestOptions options) {", kind: ""),
    CodeLine(old: "10", new: "10", text: "        this.options = options;", kind: ""),
    CodeLine(old: "11", new: "11", text: "    }", kind: ""),
    CodeLine(old: "12", new: "12", text: "", kind: ""),
    CodeLine(old: "13", new: "13", text: "    public Response execute(Request request) {", kind: ""),
    CodeLine(old: "14", new: "", text: "        Duration timeout = Duration.ofSeconds(10);", kind: "-"),
    CodeLine(old: "", new: "14", text: "        Duration timeout = options.timeout();", kind: "+"),
    CodeLine(old: "15", new: "15", text: "        try (Response response = client.send(request)) {", kind: ""),
    CodeLine(old: "16", new: "16", text: "            if (!response.isSuccessful()) {", kind: ""),
    CodeLine(old: "17", new: "17", text: "                throw new RequestException(response.code());", kind: ""),
    CodeLine(old: "18", new: "18", text: "            }", kind: ""),
    CodeLine(old: "19", new: "19", text: "            return response;", kind: ""),
    CodeLine(old: "20", new: "20", text: "        }", kind: ""),
    CodeLine(old: "21", new: "21", text: "    }", kind: ""),
    CodeLine(old: "22", new: "22", text: "}", kind: "")
]

struct DiffCard: View {
    let theme: Theme
    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)

            Txt(text: "HttpClient.java", size: 14, weight: .semibold, color: theme.text)
                .offset(x: 20, y: 16)
            Txt(text: "src / main / java / network", size: 10.5, color: theme.secondary)
                .offset(x: 20, y: 37)

            HStack(spacing: 1) {
                Text("统一").font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(theme.surface)
                    .padding(.horizontal, 9).frame(height: 22)
                    .background(theme.text, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text("并排").font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(theme.secondary)
                    .padding(.horizontal, 9).frame(height: 22)
            }
            .padding(2)
            .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .offset(x: 864, y: 15)

            HStack(spacing: 6) {
                Text("HEAD → 工作区").font(.system(size: 10.5, weight: .medium)).foregroundStyle(theme.secondary)
                Text("+38").font(.system(size: 10.5, weight: .semibold, design: .monospaced)).foregroundStyle(theme.added)
                Text("−12").font(.system(size: 10.5, weight: .semibold, design: .monospaced)).foregroundStyle(theme.removed)
                Spacer(minLength: 0)
                Text("UTF-8 · Java").font(.system(size: 10)).foregroundStyle(theme.secondary.opacity(0.85))
            }
            .frame(width: 920)
            .offset(x: 20, y: 58)

            VStack(spacing: 0) {
                ForEach(Array(codeLines.enumerated()), id: \.offset) { _, line in
                    HStack(spacing: 0) {
                        Text(line.old)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(theme.secondary.opacity(0.8))
                            .frame(width: 34, height: 20, alignment: .trailing)
                        Text(line.new)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(theme.secondary.opacity(0.8))
                            .frame(width: 38, height: 20, alignment: .trailing)
                        Text(line.kind == "+" ? "+" : (line.kind == "-" ? "−" : " "))
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(line.kind == "+" ? theme.added : theme.removed)
                            .frame(width: 18, height: 20)
                        Text(line.text)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(theme.text)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(width: 920, height: 20)
                    .background(line.kind == "+" ? theme.added.opacity(theme.isDark ? 0.16 : 0.09)
                                : (line.kind == "-" ? theme.removed.opacity(theme.isDark ? 0.16 : 0.08) : .clear))
                }
            }
            .offset(x: 20, y: 86)
        }
        .frame(width: 960, height: 555)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Window

struct AppWindow: View {
    let theme: Theme
    let graphRows: [GraphRow]

    var body: some View {
        ZStack(alignment: .topLeading) {
            theme.background

            // Toolbar
            HStack(spacing: 7) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(theme.text.opacity(index == 0 ? 0.30 : 0.20))
                        .frame(width: 11, height: 11)
                }
            }
            .offset(x: 20, y: 24)

            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(theme.accent)
                    .frame(width: 22, height: 22)
                    .overlay(
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.white)
                    )
                Txt(text: "efb-standard", size: 12.5, weight: .semibold, color: theme.text)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                Txt(text: "hotfix/request-timeout", size: 12, weight: .medium, color: theme.secondary)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(theme.secondary)
            }
            .offset(x: 70, y: 19)

            HStack(spacing: 4) {
                Text("工作区").font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(theme.secondary)
                    .frame(width: 84, height: 30)
                Text("提交历史").font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(theme.surface)
                    .frame(width: 84, height: 30)
                    .background(theme.text, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .offset(x: 634, y: 14)

            HStack(spacing: 18) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.down").font(.system(size: 10, weight: .medium))
                    Text("拉取").font(.system(size: 12, weight: .medium))
                }
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up").font(.system(size: 10, weight: .medium))
                    Text("推送").font(.system(size: 12, weight: .medium))
                }
                HStack(spacing: 4) {
                    Image(systemName: "sparkles").font(.system(size: 10, weight: .medium))
                    Text("AI 审查").font(.system(size: 12, weight: .medium))
                }
            }
            .foregroundStyle(theme.secondary)
            .offset(x: 1224, y: 20)

            HistoryCard(theme: theme, graphRows: Array(graphRows.prefix(9)), selectedRow: 0, height: 871)
                .offset(x: 20, y: 72)

            SummaryCard(theme: theme)
                .offset(x: 440, y: 72)
            FilesCard(theme: theme)
                .offset(x: 1036, y: 72)
            DiffCard(theme: theme)
                .offset(x: 440, y: 388)
        }
        .frame(width: 1440, height: 963)
    }
}



// MARK: - Dense history

struct DensityStyle {
    let rowHeight: CGFloat
    let subjectSize: CGFloat
    let metaSize: CGFloat
    let textTop: CGFloat
    let spacing: CGFloat
    let textX: CGFloat
    let selectionHeight: CGFloat
    let metrics: GraphMetrics

    static let compact = DensityStyle(
        rowHeight: 44, subjectSize: 13.5, metaSize: 10.5, textTop: 5, spacing: 2,
        textX: 84, selectionHeight: 40,
        metrics: GraphMetrics(laneSpacing: 16, inset: 14, nodeRadius: 3.8, mergeRadius: 4.1,
                               haloRadius: 6.2, gutterWidth: 60)
    )

    static let comfortable = DensityStyle(
        rowHeight: 52, subjectSize: 14, metaSize: 11, textTop: 7, spacing: 3,
        textX: 84, selectionHeight: 48,
        metrics: GraphMetrics(laneSpacing: 16, inset: 14, nodeRadius: 4.0, mergeRadius: 4.3,
                               haloRadius: 6.6, gutterWidth: 60)
    )

    static let current = DensityStyle(
        rowHeight: 78, subjectSize: 14, metaSize: 11, textTop: 15, spacing: 5,
        textX: 76, selectionHeight: 72,
        metrics: GraphMetrics()
    )
}

struct CompactHistoryRowView: View {
    let commit: MockCommit
    let theme: Theme
    let width: CGFloat
    let rowHeight: CGFloat
    let subjectSize: CGFloat
    let metaSize: CGFloat
    let textX: CGFloat
    let top: CGFloat
    let spacing: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            HStack(spacing: 5) {
                Txt(text: commit.subject, size: subjectSize, weight: .semibold, color: theme.text, lineLimit: 1)
                if commit.pendingPush { PendingBadge(theme: theme) }
            }
            HStack(spacing: 4) {
                ForEach(Array(commit.refs.prefix(2).enumerated()), id: \.offset) { _, ref in
                    RefChip(ref: ref, theme: theme)
                }
                Txt(text: commit.author, size: metaSize, color: theme.secondary)
                Txt(text: "·", size: metaSize, color: theme.secondary.opacity(0.6))
                Txt(text: commit.time, size: metaSize, color: theme.secondary)
                Txt(text: "·", size: metaSize, color: theme.secondary.opacity(0.6))
                Txt(text: commit.hash, size: metaSize - 1, color: theme.secondary.opacity(0.9), mono: true)
            }
            .frame(height: 18)
        }
        .frame(width: width - textX - 14, alignment: .leading)
        .offset(x: textX, y: top)
    }
}

struct CompactHistoryCard: View {
    let theme: Theme
    let graphRows: [GraphRow]
    let selectedRow: Int
    let height: CGFloat
    let width: CGFloat = 408
    var style: DensityStyle = .compact

    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)

            Txt(text: "提交历史", size: 22, weight: .semibold, color: theme.text)
                .offset(x: 20, y: 17)

            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(theme.accent)
                    Txt(text: "Git", size: 12, weight: .medium, color: theme.secondary)
                }
                .frame(width: 48, height: 27, alignment: .leading)

                HStack(spacing: 5) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(theme.secondary)
                    Txt(text: "所有分支", size: 12, weight: .medium, color: theme.secondary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(theme.secondary)
                }
                .padding(.horizontal, 8)
                .frame(height: 27)
                .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                Spacer(minLength: 0)
                IconBox(system: "text.magnifyingglass", theme: theme, size: 27)
                IconBox(system: "doc.text.magnifyingglass", theme: theme, size: 27)
            }
            .frame(width: width - 40, height: 27)
            .offset(x: 20, y: 56)

            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(theme.secondary)
                    Txt(text: "搜索已加载的提交、作者、版本号…", size: 11.5, color: theme.secondary.opacity(0.9))
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 9)
                .frame(width: 328, height: 30)
                .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                IconBox(system: "line.3.horizontal.decrease", theme: theme, size: 30)
            }
            .offset(x: 20, y: 91)

            HStack(spacing: 5) {
                Image(systemName: "arrow.up.circle")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(theme.accent.opacity(0.85))
                Txt(text: "基于已获取的 origin/main · 1 条待推送", size: 10.5, color: theme.secondary)
                Spacer(minLength: 0)
            }
            .frame(width: width - 40, height: 16)
            .offset(x: 20, y: 127)

            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(theme.selection)
                .frame(width: width - 12, height: style.selectionHeight)
                .offset(x: 6, y: 150 + (style.rowHeight - style.selectionHeight) / 2)

            GraphGutter(rows: graphRows, theme: theme, rowHeight: style.rowHeight, selectedRow: selectedRow, metrics: style.metrics)
                .offset(x: 14, y: 150)

            ForEach(Array(commits.prefix(graphRows.count).enumerated()), id: \.element.id) { index, commit in
                CompactHistoryRowView(commit: commit, theme: theme, width: width, rowHeight: style.rowHeight,
                                      subjectSize: style.subjectSize, metaSize: style.metaSize,
                                      textX: style.textX, top: style.textTop, spacing: style.spacing)
                    .offset(y: 150 + CGFloat(index) * style.rowHeight)
            }

            HStack(spacing: 8) {
                Txt(text: "已加载 150 条 · 当前显示 \(graphRows.count) 条", size: 10.5, color: theme.secondary)
                Spacer(minLength: 0)
                Txt(text: "加载更早的提交", size: 10.5, weight: .medium, color: theme.accent)
            }
            .frame(width: width - 40, height: 20)
            .offset(x: 20, y: height - 32)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct DenseAppWindow: View {
    let theme: Theme
    let graphRows: [GraphRow]
    var style: DensityStyle = .compact

    private var visibleCount: Int {
        min(commits.count, max(1, Int((871.0 - 150.0 - 34.0) / style.rowHeight)))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            theme.background

            HStack(spacing: 7) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(theme.text.opacity(index == 0 ? 0.30 : 0.20))
                        .frame(width: 11, height: 11)
                }
            }
            .offset(x: 20, y: 24)

            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(theme.accent)
                    .frame(width: 22, height: 22)
                    .overlay(
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.white)
                    )
                Txt(text: "efb-standard", size: 12.5, weight: .semibold, color: theme.text)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                Txt(text: "hotfix/request-timeout", size: 12, weight: .medium, color: theme.secondary)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(theme.secondary)
            }
            .offset(x: 70, y: 19)

            HStack(spacing: 4) {
                Text("工作区").font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(theme.secondary)
                    .frame(width: 84, height: 30)
                Text("提交历史").font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(theme.surface)
                    .frame(width: 84, height: 30)
                    .background(theme.text, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .offset(x: 634, y: 14)

            HStack(spacing: 18) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.down").font(.system(size: 10, weight: .medium))
                    Text("拉取").font(.system(size: 12, weight: .medium))
                }
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up").font(.system(size: 10, weight: .medium))
                    Text("推送").font(.system(size: 12, weight: .medium))
                }
                HStack(spacing: 4) {
                    Image(systemName: "sparkles").font(.system(size: 10, weight: .medium))
                    Text("AI 审查").font(.system(size: 12, weight: .medium))
                }
            }
            .foregroundStyle(theme.secondary)
            .offset(x: 1224, y: 20)

            CompactHistoryCard(theme: theme, graphRows: Array(graphRows.prefix(visibleCount)), selectedRow: 0, height: 871, style: style)
                .offset(x: 20, y: 72)

            SummaryCard(theme: theme)
                .offset(x: 440, y: 72)
            FilesCard(theme: theme)
                .offset(x: 1036, y: 72)
            DiffCard(theme: theme)
                .offset(x: 440, y: 388)
        }
        .frame(width: 1440, height: 963)
    }
}

// MARK: - Density comparison

struct DensityPanel: View {
    let theme: Theme
    let title: String
    let caption: String
    let rows: [GraphRow]
    let style: DensityStyle
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)
            Txt(text: title, size: 18, weight: .semibold, color: theme.text)
                .offset(x: 20, y: 18)
            Txt(text: caption, size: 10.5, color: theme.secondary)
                .offset(x: 20, y: 45)

            RoundedRectangle(cornerRadius: style.rowHeight < 60 ? 7 : 9, style: .continuous)
                .fill(theme.selection)
                .frame(width: width - 12, height: style.selectionHeight)
                .offset(x: 6, y: 80 + (style.rowHeight - style.selectionHeight) / 2)

            GraphGutter(rows: rows, theme: theme, rowHeight: style.rowHeight, selectedRow: 0, metrics: style.metrics)
                .offset(x: 14, y: 80)

            ForEach(Array(Array(commits.prefix(rows.count)).enumerated()), id: \.element.id) { index, commit in
                CompactHistoryRowView(
                    commit: commit,
                    theme: theme,
                    width: width,
                    rowHeight: style.rowHeight,
                    subjectSize: style.subjectSize,
                    metaSize: style.metaSize,
                    textX: style.textX,
                    top: style.textTop,
                    spacing: style.spacing
                )
                .offset(y: 80 + CGFloat(index) * style.rowHeight)
            }

            Txt(text: "\(Int(style.rowHeight))pt 行高 · \(rows.count) 条 / \(rows.count * Int(style.rowHeight))pt",
                size: 10, color: theme.secondary.opacity(0.9))
                .offset(x: 20, y: height - 24)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct MetricCard: View {
    let theme: Theme
    let eyebrow: String
    let value: String
    let detail: String
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)
            Txt(text: eyebrow, size: 10, weight: .medium, color: theme.secondary)
                .offset(x: 18, y: 16)
            Txt(text: value, size: 25, weight: .semibold, color: theme.text)
                .offset(x: 18, y: 38)
            Txt(text: detail, size: 10, color: theme.secondary)
                .offset(x: 18, y: 78)
        }
        .frame(width: width, height: 116)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct DensityComparisonSheet: View {
    let theme: Theme
    let rows: [GraphRow]

    var body: some View {
        ZStack(alignment: .topLeading) {
            theme.background

            Txt(text: "行高与图列比例 · 为什么不显瘦", size: 26, weight: .semibold, color: theme.text)
                .offset(x: 40, y: 30)
            Txt(text: "同一套暖灰界面，只调整密度、轨道间距和节点尺度；不把 VS Code 的网页表格搬进来。", size: 12.5, color: theme.secondary)
                .offset(x: 40, y: 68)
            Txt(text: "RepHub · 2026-11-23 · 设计稿 v2", size: 10.5, color: theme.secondary.opacity(0.8))
                .offset(x: 1240, y: 40)

            DensityPanel(theme: theme, title: "现在", caption: "78pt 行高 · 52pt 图列 · 3 轨",
                         rows: Array(rows.prefix(7)), style: .current,
                         width: 680, height: 660)
                .offset(x: 40, y: 110)

            DensityPanel(theme: theme, title: "优化后", caption: "44pt 行高 · 60pt 图列 · 3 轨",
                         rows: Array(rows.prefix(12)), style: .compact,
                         width: 680, height: 660)
                .offset(x: 720, y: 110)

            MetricCard(theme: theme, eyebrow: "行高", value: "78 → 44", detail: "−44%，去掉的是行内空白，不是信息", width: 335)
                .offset(x: 40, y: 786)
            MetricCard(theme: theme, eyebrow: "轨道间距", value: "12 → 16", detail: "+33%，给曲线和节点横向展开的余地", width: 335)
                .offset(x: 385, y: 786)
            MetricCard(theme: theme, eyebrow: "图格宽高比", value: "0.67 → 1.36", detail: "3 轨时图列不再“瘦高”，曲线可读", width: 335)
                .offset(x: 730, y: 786)
            MetricCard(theme: theme, eyebrow: "同高可见", value: "7 → 12 条", detail: "+71%，长历史滚动次数明显下降", width: 335)
                .offset(x: 1075, y: 786)

            Text("结论：先降行高，再放大轨道间距。图列绝对宽度只从 52pt 增到 60pt，观感变化主要来自纵向压缩。")
                .font(.system(size: 10.5))
                .foregroundStyle(theme.secondary)
                .offset(x: 40, y: 920)
        }
        .frame(width: 1440, height: 960)
    }
}

// MARK: - Detail sheet

struct OldGraphGutter: View {
    let rows: [GraphRow]
    let theme: Theme
    let rowHeight: CGFloat
    let width: CGFloat = 36
    let laneSpacing: CGFloat = 11
    let inset: CGFloat = 7

    private func x(_ lane: Int) -> CGFloat { inset + CGFloat(lane) * laneSpacing }
    private func color(_ lane: Int) -> Color {
        switch lane % 3 {
        case 1: return Color(hex: 0xAF52DE)
        case 2: return Color(hex: 0x007AFF)
        default: return theme.accent
        }
    }

    var body: some View {
        Canvas { context, size in
            func top(_ i: Int) -> CGFloat { CGFloat(i) * rowHeight }
            func center(_ i: Int) -> CGFloat { top(i) + rowHeight / 2 }
            func line(_ a: CGPoint, _ b: CGPoint, _ lane: Int, _ opacity: Double) {
                var p = Path(); p.move(to: a); p.addLine(to: b)
                context.stroke(p, with: .color(color(lane).opacity(opacity)), lineWidth: 1.3)
            }
            for (i, row) in rows.enumerated() {
                for lane in row.passThrough {
                    line(CGPoint(x: x(lane.source), y: top(i)), CGPoint(x: x(lane.target), y: top(i + 1)), lane.source, 0.52)
                }
                if row.hasIncomingCurrent {
                    line(CGPoint(x: x(row.currentLane), y: top(i)), CGPoint(x: x(row.currentLane), y: center(i)), row.currentLane, 0.60)
                }
                for lane in row.parentLanes {
                    line(CGPoint(x: x(row.currentLane), y: center(i)), CGPoint(x: x(lane), y: top(i + 1)), lane, 0.70)
                }
                let cx = x(row.currentLane), cy = center(i)
                context.fill(Path(ellipseIn: CGRect(x: cx - 3.5, y: cy - 3.5, width: 7, height: 7)),
                             with: .color(color(row.currentLane)))
            }
        }
        .frame(width: width, height: rowHeight * CGFloat(rows.count))
    }
}

struct DetailRow: View {
    let commit: MockCommit
    let theme: Theme
    let width: CGFloat
    let textX: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Txt(text: commit.subject, size: 14, weight: .semibold, color: theme.text, lineLimit: 1)
                if commit.pendingPush { PendingBadge(theme: theme) }
            }
            HStack(spacing: 5) {
                ForEach(Array(commit.refs.prefix(2).enumerated()), id: \.offset) { _, ref in
                    RefChip(ref: ref, theme: theme)
                }
                Txt(text: commit.author, size: 11, color: theme.secondary)
                Txt(text: "·", size: 11, color: theme.secondary.opacity(0.6))
                Txt(text: commit.time, size: 11, color: theme.secondary)
                Txt(text: "·", size: 11, color: theme.secondary.opacity(0.6))
                Txt(text: commit.hash, size: 10.5, color: theme.secondary.opacity(0.9), mono: true)
            }
            .frame(height: 18)
        }
        .frame(width: width - textX - 20, alignment: .leading)
        .offset(x: textX, y: 15)
    }
}


struct AnnotationBadge: View {
    let number: Int
    let color: Color
    var body: some View {
        Text("\(number)")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(Color.white)
            .frame(width: 15, height: 15)
            .background(Circle().fill(color))
    }
}

struct BeforeAfterPanel: View {
    let theme: Theme
    let title: String
    let caption: String
    let rows: [GraphRow]
    let oldStyle: Bool
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)
            Txt(text: title, size: 18, weight: .semibold, color: theme.text)
                .offset(x: 20, y: 18)
            Txt(text: caption, size: 10.5, color: theme.secondary)
                .offset(x: 20, y: 45)

            if oldStyle {
                OldGraphGutter(rows: rows, theme: theme, rowHeight: 78)
                    .offset(x: 14, y: 78)
                ForEach(Array(Array(commits.prefix(rows.count)).enumerated()), id: \.element.id) { index, commit in
                    DetailRow(commit: commit, theme: theme, width: width, textX: 58)
                        .offset(y: 78 + CGFloat(index) * 78)
                }
            } else {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(theme.selection)
                    .frame(width: width - 12, height: 70)
                    .offset(x: 6, y: 83)
                GraphGutter(rows: rows, theme: theme, rowHeight: 76, selectedRow: 0)
                    .offset(x: 14, y: 80)
                ForEach(Array(Array(commits.prefix(rows.count)).enumerated()), id: \.element.id) { index, commit in
                    DetailRow(commit: commit, theme: theme, width: width, textX: 76)
                        .offset(y: 80 + CGFloat(index) * 76)
                }
            }

            if oldStyle {
                AnnotationBadge(number: 1, color: Color(hex: 0xB8792A)).offset(x: width - 32, y: 78 + 2 * 78 + 22)
                AnnotationBadge(number: 2, color: Color(hex: 0xB8792A)).offset(x: width - 32, y: 78 + 4 * 78 + 22)
                AnnotationBadge(number: 3, color: Color(hex: 0xB8792A)).offset(x: width - 32, y: 78 + 5 * 78 + 22)
                Text("① 换轨后颜色断裂　② 合并与普通提交同形　③ 对角直线穿过行中心")
                    .font(.system(size: 9.5))
                    .foregroundStyle(theme.secondary)
                    .offset(x: 20, y: 560)
            } else {
                AnnotationBadge(number: 1, color: theme.accent).offset(x: width - 32, y: 80 + 0 * 76 + 22)
                AnnotationBadge(number: 2, color: theme.accent).offset(x: width - 32, y: 80 + 2 * 76 + 22)
                AnnotationBadge(number: 3, color: theme.accent).offset(x: width - 32, y: 80 + 4 * 76 + 22)
                Text("① HEAD 外环与选中环　② 颜色跟随轨道身份　③ 合并节点空心可辨")
                    .font(.system(size: 9.5))
                    .foregroundStyle(theme.secondary)
                    .offset(x: 20, y: 560)
            }
        }
        .frame(width: width, height: 600)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct Swatch: View {
    let color: Color
    let name: String
    let hex: String
    let theme: Theme
    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(color)
                .frame(width: 22, height: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(name).font(.system(size: 10.5, weight: .medium)).foregroundStyle(theme.text)
                Text(hex).font(.system(size: 9, design: .monospaced)).foregroundStyle(theme.secondary)
            }
        }
    }
}

struct NodeSample: View {
    let kind: String
    let theme: Theme
    var body: some View {
        Canvas { context, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let color = theme.lanes[0]
            context.fill(Path(ellipseIn: CGRect(x: c.x - 7.2, y: c.y - 7.2, width: 14.4, height: 14.4)),
                         with: .color(theme.surface))
            if kind == "head" {
                context.stroke(Path(ellipseIn: CGRect(x: c.x - 8.2, y: c.y - 8.2, width: 16.4, height: 16.4)),
                               with: .color(color.opacity(0.26)), style: StrokeStyle(lineWidth: 2))
                context.fill(Path(ellipseIn: CGRect(x: c.x - 4.2, y: c.y - 4.2, width: 8.4, height: 8.4)),
                             with: .color(color))
            } else if kind == "merge" {
                context.stroke(Path(ellipseIn: CGRect(x: c.x - 4.5, y: c.y - 4.5, width: 9, height: 9)),
                               with: .color(color), style: StrokeStyle(lineWidth: 2))
            } else {
                context.fill(Path(ellipseIn: CGRect(x: c.x - 4.2, y: c.y - 4.2, width: 8.4, height: 8.4)),
                             with: .color(color))
            }
        }
        .frame(width: 26, height: 26)
    }
}

struct LineSample: View {
    let width: CGFloat
    let opacity: Double
    let theme: Theme
    var body: some View {
        Canvas { context, size in
            var p = Path()
            p.move(to: CGPoint(x: 4, y: size.height * 0.62))
            p.addCurve(to: CGPoint(x: size.width - 4, y: size.height * 0.38),
                       control1: CGPoint(x: size.width * 0.35, y: size.height * 0.62),
                       control2: CGPoint(x: size.width * 0.65, y: size.height * 0.38))
            context.stroke(p, with: .color(theme.lanes[0].opacity(opacity)),
                           style: StrokeStyle(lineWidth: width, lineCap: .round))
        }
        .frame(width: 92, height: 18)
    }
}

struct DetailSpecCard: View {
    let theme: Theme
    let width: CGFloat
    let height: CGFloat
    let content: () -> AnyView

    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)
            content()
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct GraphDetailSheet: View {
    let theme: Theme
    let rows: [GraphRow]

    private var shortRows: [GraphRow] { Array(rows.prefix(6)) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            theme.background

            Txt(text: "提交图 · 视觉优化对照", size: 26, weight: .semibold, color: theme.text)
                .offset(x: 40, y: 30)
            Txt(text: "同一段仓库历史，同一套暖灰界面；只改变轨道语义、线形与节点，不改变信息结构。", size: 12.5, color: theme.secondary)
                .offset(x: 40, y: 68)
            Txt(text: "RepHub · 2026-11-23 · 设计稿", size: 10.5, color: theme.secondary.opacity(0.8))
                .offset(x: 1240, y: 40)

            BeforeAfterPanel(
                theme: theme,
                title: "现在",
                caption: "3 条轨道 · 行高 78 · 间距 11 · 颜色按轨道序号取模",
                rows: shortRows,
                oldStyle: true,
                width: 680
            )
            .offset(x: 40, y: 110)

            BeforeAfterPanel(
                theme: theme,
                title: "优化后",
                caption: "3 条轨道 · 行高 76 · 间距 12 · 颜色跟随轨道身份",
                rows: shortRows,
                oldStyle: false,
                width: 680
            )
            .offset(x: 720, y: 110)

            // Spec 1: lane palette
            DetailSpecCard(theme: theme, width: 446, height: 206) {
                AnyView(
                    ZStack(alignment: .topLeading) {
                        Txt(text: "颜色 · 跟随轨道身份", size: 13, weight: .semibold, color: theme.text)
                            .offset(x: 18, y: 16)
                        Txt(text: "同一轨道从创建到汇入保持同色，不再按序号跳变。", size: 10, color: theme.secondary)
                            .offset(x: 18, y: 38)
                        VStack(alignment: .leading, spacing: 9) {
                            HStack(spacing: 18) {
                                Swatch(color: theme.lanes[0], name: "翡翠", hex: "#2C8266", theme: theme)
                                Swatch(color: theme.lanes[1], name: "薰衣草", hex: "#7A6CA6", theme: theme)
                                Swatch(color: theme.lanes[2], name: "黛蓝", hex: "#4E7292", theme: theme)
                            }
                            HStack(spacing: 18) {
                                Swatch(color: theme.lanes[3], name: "陶土", hex: "#A46850", theme: theme)
                                Swatch(color: theme.lanes[4], name: "梅紫", hex: "#8B5C7A", theme: theme)
                                Swatch(color: theme.lanes[5], name: "橄榄", hex: "#6C754B", theme: theme)
                            }
                        }
                        .offset(x: 18, y: 66)
                        Text("颜色令牌由 Lane 携带；不按 lane % n 计算。")
                            .font(.system(size: 9.5))
                            .foregroundStyle(theme.secondary.opacity(0.9))
                            .offset(x: 18, y: 146)
                    }
                )
            }
            .offset(x: 40, y: 726)

            // Spec 2: node semantics
            DetailSpecCard(theme: theme, width: 446, height: 206) {
                AnyView(
                    ZStack(alignment: .topLeading) {
                        Txt(text: "节点 · 提交类型可辨", size: 13, weight: .semibold, color: theme.text)
                            .offset(x: 18, y: 16)
                        Txt(text: "不只靠颜色区分：HEAD、普通提交、合并提交各有形状。", size: 10, color: theme.secondary)
                            .offset(x: 18, y: 38)
                        HStack(spacing: 26) {
                            VStack(spacing: 5) {
                                NodeSample(kind: "head", theme: theme)
                                Text("HEAD / 选中").font(.system(size: 9.5)).foregroundStyle(theme.secondary)
                            }
                            VStack(spacing: 5) {
                                NodeSample(kind: "normal", theme: theme)
                                Text("普通提交").font(.system(size: 9.5)).foregroundStyle(theme.secondary)
                            }
                            VStack(spacing: 5) {
                                NodeSample(kind: "merge", theme: theme)
                                Text("合并提交").font(.system(size: 9.5)).foregroundStyle(theme.secondary)
                            }
                        }
                        .offset(x: 22, y: 80)
                        Text("外环 2pt · 圆点 8.4pt · 合并节点 9pt 空心")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(theme.secondary.opacity(0.9))
                            .offset(x: 18, y: 166)
                    }
                )
            }
            .offset(x: 496, y: 726)

            // Spec 3: lines, labels, overflow
            DetailSpecCard(theme: theme, width: 448, height: 206) {
                AnyView(
                    ZStack(alignment: .topLeading) {
                        Txt(text: "线与标签 · 读得清", size: 13, weight: .semibold, color: theme.text)
                            .offset(x: 18, y: 16)
                        Txt(text: "连线退到背景，分支和标签进入列表。", size: 10, color: theme.secondary)
                            .offset(x: 18, y: 38)

                        HStack(spacing: 10) {
                            LineSample(width: 1.5, opacity: 0.38, theme: theme)
                            Text("途经 1.5pt / 38%").font(.system(size: 9, design: .monospaced)).foregroundStyle(theme.secondary)
                        }
                        .offset(x: 18, y: 64)
                        HStack(spacing: 10) {
                            LineSample(width: 2.0, opacity: 0.52, theme: theme)
                            Text("当前 2.0pt / 52%").font(.system(size: 9, design: .monospaced)).foregroundStyle(theme.secondary)
                        }
                        .offset(x: 18, y: 92)

                        HStack(spacing: 6) {
                            RefChip(ref: MockRef(name: "main", isTag: false), theme: theme)
                            RefChip(ref: MockRef(name: "origin/main", isTag: false), theme: theme)
                            RefChip(ref: MockRef(name: "v1.3.0", isTag: true), theme: theme)
                        }
                        .offset(x: 18, y: 126)

                        Text("超过 6 条轨道：只保留一次栏头提示，不在每行画箭头")
                            .font(.system(size: 9))
                            .foregroundStyle(theme.secondary.opacity(0.9))
                            .offset(x: 18, y: 172)
                    }
                )
            }
            .offset(x: 952, y: 726)
        }
        .frame(width: 1440, height: 960)
    }
}


struct DensityComparisonThreeWay: View {
    let theme: Theme
    let rows: [GraphRow]

    var body: some View {
        ZStack(alignment: .topLeading) {
            theme.background

            Txt(text: "密度三档：44 / 52 / 78", size: 26, weight: .semibold, color: theme.text)
                .offset(x: 40, y: 30)
            Txt(text: "44 偏紧，78 偏瘦；52 保留呼吸感，同时让图格宽高比 > 1。", size: 12.5, color: theme.secondary)
                .offset(x: 40, y: 68)
            Txt(text: "RepHub · 2026-11-23 · 设计稿 v3", size: 10.5, color: theme.secondary.opacity(0.8))
                .offset(x: 1240, y: 40)

            DensityPanel(theme: theme, title: "44pt · 紧凑", caption: "12 条 / 528pt",
                         rows: Array(rows.prefix(12)), style: .compact,
                         width: 440, height: 660)
                .offset(x: 40, y: 110)

            DensityPanel(theme: theme, title: "52pt · 舒适", caption: "10 条 / 520pt",
                         rows: Array(rows.prefix(10)), style: .comfortable,
                         width: 440, height: 660)
                .offset(x: 500, y: 110)

            Text("推荐")
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(theme.accent)
                .padding(.horizontal, 7)
                .frame(height: 19)
                .background(theme.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                .offset(x: 840, y: 128)

            DensityPanel(theme: theme, title: "78pt · 当前", caption: "7 条 / 546pt",
                         rows: Array(rows.prefix(7)), style: .current,
                         width: 440, height: 660)
                .offset(x: 960, y: 110)

            MetricCard(theme: theme, eyebrow: "44pt · 紧凑", value: "12 条", detail: "偏紧：13.5 / 10.5pt 字号", width: 446)
                .offset(x: 40, y: 786)
            MetricCard(theme: theme, eyebrow: "52pt · 推荐", value: "10 条", detail: "14 / 11pt，留白和密度折中", width: 446)
                .offset(x: 498, y: 786)
            MetricCard(theme: theme, eyebrow: "78pt · 当前", value: "7 条", detail: "图格 0.67，纵向留白过多", width: 446)
                .offset(x: 956, y: 786)

            Text("同一 540pt 内容高度；52pt 不是把 44pt 简单放大，而是把字号恢复到 14 / 11，并给足上下边距。")
                .font(.system(size: 10.5))
                .foregroundStyle(theme.secondary)
                .offset(x: 40, y: 920)
        }
        .frame(width: 1440, height: 960)
    }
}


// MARK: - Redesigned history page

struct HistoryTableRowView: View {
    let commit: MockCommit
    let theme: Theme
    let width: CGFloat
    let selected: Bool
    let even: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            if even && !selected {
                Rectangle()
                    .fill(theme.text.opacity(0.012))
                    .frame(width: width, height: 40)
            }

            HStack(spacing: 5) {
                Txt(text: commit.subject, size: 14, weight: .semibold, color: theme.text, lineLimit: 1)
                ForEach(Array(commit.refs.prefix(2).enumerated()), id: \.offset) { _, ref in
                    RefChip(ref: ref, theme: theme)
                }
                if commit.pendingPush { PendingBadge(theme: theme) }
            }
            .frame(width: 780, alignment: .leading)
            .offset(x: 170, y: 11)

            Txt(text: commit.author, size: 11.5, color: theme.secondary)
                .offset(x: 980, y: 12)
            Txt(text: commit.time, size: 11.5, color: theme.secondary)
                .offset(x: 1080, y: 12)
            Txt(text: commit.hash, size: 10.5, color: theme.secondary.opacity(0.9), mono: true)
                .offset(x: 1240, y: 12)
        }
        .frame(width: width, height: 40, alignment: .topLeading)
    }
}

struct HistoryTableCard: View {
    let theme: Theme
    let rows: [GraphRow]
    let width: CGFloat = 1400
    let height: CGFloat = 412

    private let metrics = GraphMetrics(laneSpacing: 18, inset: 16, nodeRadius: 3.8,
                                       mergeRadius: 4.1, haloRadius: 6.2, gutterWidth: 140)

    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)

            Txt(text: "提交历史", size: 20, weight: .semibold, color: theme.text)
                .offset(x: 20, y: 8)
            Txt(text: "efb-standard · Git · 已加载 150 条 · 基于已获取的 origin/main",
                size: 10.5, color: theme.secondary)
                .offset(x: 20, y: 33)

            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.triangle.branch")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(theme.secondary)
                    Txt(text: "所有分支", size: 12, weight: .medium, color: theme.secondary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(theme.secondary)
                }
                .padding(.horizontal, 8)
                .frame(width: 130, height: 30, alignment: .leading)
                .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(theme.secondary)
                    Txt(text: "搜索提交、作者、分支或哈希…", size: 11.5, color: theme.secondary.opacity(0.9))
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 9)
                .frame(width: 260, height: 30)
                .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                IconBox(system: "line.3.horizontal.decrease", theme: theme, size: 30)
                IconBox(system: "doc.text.magnifyingglass", theme: theme, size: 30)
            }
            .offset(x: 906, y: 10)

            Rectangle()
                .fill(theme.text.opacity(0.018))
                .frame(width: width, height: 28)
                .offset(y: 52)

            Txt(text: "分支图", size: 10, weight: .medium, color: theme.secondary)
                .offset(x: 20, y: 59)
            Txt(text: "提交说明", size: 10, weight: .medium, color: theme.secondary)
                .offset(x: 170, y: 59)
            Txt(text: "作者", size: 10, weight: .medium, color: theme.secondary)
                .offset(x: 980, y: 59)
            Txt(text: "时间", size: 10, weight: .medium, color: theme.secondary)
                .offset(x: 1080, y: 59)
            Txt(text: "哈希", size: 10, weight: .medium, color: theme.secondary)
                .offset(x: 1240, y: 59)

            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(theme.selection)
                .frame(width: width - 12, height: 36)
                .offset(x: 6, y: 82)

            GraphGutter(rows: rows, theme: theme, rowHeight: 40, selectedRow: 0, metrics: metrics)
                .offset(x: 20, y: 80)

            ForEach(Array(commits.prefix(rows.count).enumerated()), id: \.element.id) { index, commit in
                HistoryTableRowView(commit: commit, theme: theme, width: width, selected: index == 0, even: index % 2 == 1)
                    .offset(y: 80 + CGFloat(index) * 40)
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct HistoryDetailHeader: View {
    let theme: Theme
    let width: CGFloat
    var body: some View {
        ZStack(alignment: .topLeading) {
            Txt(text: "fix: 优化请求超时与连接释放", size: 17, weight: .semibold, color: theme.text)
                .offset(x: 20, y: 7)
            HStack(spacing: 6) {
                Txt(text: "4a72d9c · zym · 2026年11月23日 10:42", size: 11, color: theme.secondary)
                RefChip(ref: MockRef(name: "hotfix/request-timeout", isTag: false), theme: theme)
                PendingBadge(theme: theme)
            }
            .offset(x: 20, y: 30)

            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    Image(systemName: "doc.on.doc").font(.system(size: 9.5))
                    Text("复制说明").font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(theme.secondary)
                HStack(spacing: 4) {
                    Image(systemName: "arrow.left.arrow.right").font(.system(size: 9.5))
                    Text("比较版本").font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(theme.secondary)
                HStack(spacing: 4) {
                    Image(systemName: "sparkles").font(.system(size: 9.5))
                    Text("AI 审查").font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(theme.accent)
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 9.5))
                    Text("专注差异").font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(theme.secondary)
                .padding(.horizontal, 8)
                .frame(height: 24)
                .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .offset(x: 1090, y: 10)
        }
        .frame(width: width, height: 48, alignment: .topLeading)
    }
}

struct CompactSummaryCard: View {
    let theme: Theme
    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)
            Txt(text: "提交说明", size: 11.5, weight: .medium, color: theme.secondary)
                .offset(x: 16, y: 14)
            Txt(text: "展开", size: 10, weight: .medium, color: theme.accent)
                .offset(x: 320, y: 15)
            Txt(text: "统一请求超时配置，避免不同调用入口使用不同的超时值。\n\n补充异常处理，并确保响应资源在请求完成后及时关闭；同时复用连接池，减少重复握手开销。",
                size: 13, color: theme.text, width: 328, lineLimit: 5, lineSpacing: 4)
                .offset(x: 16, y: 36)
            HStack(spacing: 4) {
                Image(systemName: "doc.on.doc").font(.system(size: 9))
                Text("复制说明").font(.system(size: 10.5, weight: .medium))
            }
            .foregroundStyle(theme.secondary)
            .offset(x: 16, y: 158)
        }
        .frame(width: 360, height: 190)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct CompactFileRow: View {
    let name: String
    let status: String
    let added: Int
    let removed: Int
    let theme: Theme
    var selected: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "doc.text").font(.system(size: 10.5)).foregroundStyle(theme.secondary)
            Text(name).font(.system(size: 12)).foregroundStyle(theme.text).lineLimit(1)
            Spacer(minLength: 0)
            Text(status)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(status == "A" ? theme.added : theme.accent)
                .frame(width: 10)
            Text("+\(added)").font(.system(size: 9.5, design: .monospaced)).foregroundStyle(theme.added)
            Text("−\(removed)").font(.system(size: 9.5, design: .monospaced)).foregroundStyle(theme.removed)
        }
        .padding(.horizontal, 8)
        .frame(width: 328, height: 23)
        .background(selected ? theme.selection : .clear, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

struct CompactFilesCard: View {
    let theme: Theme
    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)
            HStack(spacing: 6) {
                Txt(text: "变更的文件", size: 13, weight: .semibold, color: theme.text)
                Txt(text: "6", size: 11, color: theme.secondary)
                Spacer(minLength: 0)
                Txt(text: "src/main/java/network", size: 9.5, color: theme.secondary)
            }
            .frame(width: 328, height: 18)
            .offset(x: 16, y: 12)

            VStack(alignment: .leading, spacing: 0) {
                CompactFileRow(name: "HttpClient.java", status: "M", added: 38, removed: 12, theme: theme, selected: true)
                CompactFileRow(name: "RequestOptions.java", status: "M", added: 12, removed: 4, theme: theme)
                CompactFileRow(name: "ResponseHandler.java", status: "M", added: 8, removed: 6, theme: theme)
                CompactFileRow(name: "application.yml", status: "M", added: 2, removed: 2, theme: theme)
                CompactFileRow(name: "更新说明.md", status: "A", added: 9, removed: 0, theme: theme)
                CompactFileRow(name: "README.md", status: "M", added: 1, removed: 1, theme: theme)
            }
            .offset(x: 16, y: 40)
        }
        .frame(width: 360, height: 191)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct CompactDiffCard: View {
    let theme: Theme
    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)

            Txt(text: "HttpClient.java", size: 13, weight: .semibold, color: theme.text)
                .offset(x: 16, y: 9)
            Txt(text: "src / main / java / network", size: 9.5, color: theme.secondary)
                .offset(x: 16, y: 26)

            HStack(spacing: 10) {
                Text("+38").font(.system(size: 10, design: .monospaced)).foregroundStyle(theme.added)
                Text("−12").font(.system(size: 10, design: .monospaced)).foregroundStyle(theme.removed)
                HStack(spacing: 1) {
                    Text("统一").font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(theme.surface)
                        .padding(.horizontal, 7).frame(height: 20)
                        .background(theme.text, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    Text("并排").font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(theme.secondary)
                        .padding(.horizontal, 7).frame(height: 20)
                }
                .padding(2)
                .background(theme.text.opacity(0.045), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .offset(x: 840, y: 8)

            VStack(spacing: 0) {
                ForEach(Array(codeLines.prefix(16).enumerated()), id: \.offset) { _, line in
                    HStack(spacing: 0) {
                        Text(line.old)
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(theme.secondary.opacity(0.85))
                            .frame(width: 32, height: 21, alignment: .trailing)
                        Text(line.new)
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(theme.secondary.opacity(0.85))
                            .frame(width: 34, height: 21, alignment: .trailing)
                        Text(line.kind == "+" ? "+" : (line.kind == "-" ? "−" : " "))
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(line.kind == "+" ? theme.added : theme.removed)
                            .frame(width: 16, height: 21)
                        Text(line.text)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(theme.text)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(width: 996, height: 21)
                    .background(line.kind == "+" ? theme.added.opacity(theme.isDark ? 0.16 : 0.09)
                                : (line.kind == "-" ? theme.removed.opacity(theme.isDark ? 0.16 : 0.08) : .clear))
                }
            }
            .offset(x: 16, y: 44)
        }
        .frame(width: 1028, height: 393)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct RedesignHistoryWindow: View {
    let theme: Theme
    let graphRows: [GraphRow]

    var body: some View {
        ZStack(alignment: .topLeading) {
            theme.background

            HStack(spacing: 7) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(theme.text.opacity(index == 0 ? 0.30 : 0.20))
                        .frame(width: 11, height: 11)
                }
            }
            .offset(x: 20, y: 24)

            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(theme.accent)
                    .frame(width: 22, height: 22)
                    .overlay(
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.white)
                    )
                Txt(text: "efb-standard", size: 12.5, weight: .semibold, color: theme.text)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                Txt(text: "hotfix/request-timeout", size: 12, weight: .medium, color: theme.secondary)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(theme.secondary)
            }
            .offset(x: 70, y: 19)

            HStack(spacing: 4) {
                Text("工作区").font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(theme.secondary)
                    .frame(width: 84, height: 30)
                Text("提交历史").font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(theme.surface)
                    .frame(width: 84, height: 30)
                    .background(theme.text, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .offset(x: 634, y: 14)

            HStack(spacing: 18) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.down").font(.system(size: 10, weight: .medium))
                    Text("拉取").font(.system(size: 12, weight: .medium))
                }
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up").font(.system(size: 10, weight: .medium))
                    Text("推送").font(.system(size: 12, weight: .medium))
                }
                HStack(spacing: 4) {
                    Image(systemName: "sparkles").font(.system(size: 10, weight: .medium))
                    Text("AI 审查").font(.system(size: 12, weight: .medium))
                }
            }
            .foregroundStyle(theme.secondary)
            .offset(x: 1224, y: 20)

            HistoryTableCard(theme: theme, rows: Array(graphRows.prefix(8)))
                .offset(x: 20, y: 72)

            HistoryDetailHeader(theme: theme, width: 1400)
                .offset(x: 20, y: 496)

            CompactSummaryCard(theme: theme)
                .offset(x: 20, y: 556)
            CompactFilesCard(theme: theme)
                .offset(x: 20, y: 758)
            CompactDiffCard(theme: theme)
                .offset(x: 392, y: 556)
        }
        .frame(width: 1440, height: 963)
    }
}


struct LayoutWireframePanel: View {
    let theme: Theme
    let current: Bool
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            CardBackground(theme: theme)

            Txt(text: current ? "现在" : "重新设计", size: 18, weight: .semibold, color: theme.text)
                .offset(x: 20, y: 18)
            Txt(text: current ? "左列表 408 · 右阅读 960" : "全宽历史表 1400 · 底部阅读台 1400",
                size: 10.5, color: theme.secondary)
                .offset(x: 20, y: 45)

            // window
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(theme.background)
                .frame(width: 640, height: 410)
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(theme.text.opacity(0.08), lineWidth: 1))
                .offset(x: 20, y: 76)

            if current {
                // left list
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(theme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(theme.text.opacity(0.06), lineWidth: 1))
                    .frame(width: 196, height: 390)
                    .offset(x: 30, y: 86)
                MiniHistoryStrip(theme: theme, rowCount: 9, graphWidth: 38, rowHeight: 38, width: 196)
                    .offset(x: 30, y: 86)
                Txt(text: "图 36 · 行高 78", size: 9.5, color: theme.secondary)
                    .offset(x: 34, y: 490)

                // right reader
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(theme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(theme.text.opacity(0.06), lineWidth: 1))
                    .frame(width: 414, height: 156)
                    .offset(x: 236, y: 86)
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(theme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(theme.text.opacity(0.06), lineWidth: 1))
                    .frame(width: 414, height: 222)
                    .offset(x: 236, y: 254)
                MiniBlockLines(theme: theme, count: 6, width: 370)
                    .offset(x: 258, y: 110)
                MiniDiffLines(theme: theme, count: 10, width: 370)
                    .offset(x: 258, y: 276)
                Txt(text: "差异 960 × 555", size: 9.5, color: theme.secondary)
                    .offset(x: 242, y: 490)
            } else {
                // full-width table
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(theme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(theme.text.opacity(0.06), lineWidth: 1))
                    .frame(width: 620, height: 188)
                    .offset(x: 30, y: 86)
                MiniTable(theme: theme, width: 620, rowCount: 7)
                    .offset(x: 30, y: 86)
                Txt(text: "表 1400 × 412 · 图 140 · 行高 40", size: 9.5, color: theme.secondary)
                    .offset(x: 34, y: 490)

                // detail
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(theme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(theme.text.opacity(0.06), lineWidth: 1))
                    .frame(width: 176, height: 172)
                    .offset(x: 30, y: 296)
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(theme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(theme.text.opacity(0.06), lineWidth: 1))
                    .frame(width: 430, height: 172)
                    .offset(x: 220, y: 296)
                MiniBlockLines(theme: theme, count: 4, width: 140)
                    .offset(x: 48, y: 318)
                MiniDiffLines(theme: theme, count: 6, width: 386)
                    .offset(x: 242, y: 318)
                Txt(text: "差异 1028 × 393", size: 9.5, color: theme.secondary)
                    .offset(x: 320, y: 490)
            }
        }
        .frame(width: width, height: 520)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct MiniHistoryStrip: View {
    let theme: Theme
    let rowCount: Int
    let graphWidth: CGFloat
    let rowHeight: CGFloat
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, size in
                let top: CGFloat = 0
                let inset: CGFloat = 10
                let spacing: CGFloat = 9
                for row in 0..<rowCount {
                    let y = top + CGFloat(row) * rowHeight + rowHeight / 2
                    let x = inset + CGFloat(row % 3) * spacing
                    context.fill(Path(ellipseIn: CGRect(x: x - 2.2, y: y - 2.2, width: 4.4, height: 4.4)),
                                 with: .color(theme.accent.opacity(0.8)))
                    if row < rowCount - 1 {
                        var p = Path()
                        p.move(to: CGPoint(x: x, y: y))
                        p.addLine(to: CGPoint(x: x, y: y + rowHeight))
                        context.stroke(p, with: .color(theme.accent.opacity(0.25)), lineWidth: 1)
                    }
                }
            }
            .frame(width: graphWidth, height: CGFloat(rowCount) * rowHeight)

            ForEach(0..<rowCount, id: \.self) { row in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(theme.text.opacity(row == 0 ? 0.16 : 0.08))
                    .frame(width: width - graphWidth - 16, height: 5)
                    .offset(x: graphWidth + 8, y: CGFloat(row) * rowHeight + 16)
            }
        }
    }
}

struct MiniTable: View {
    let theme: Theme
    let width: CGFloat
    let rowCount: Int

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, size in
                let graphWidth: CGFloat = 60
                let inset: CGFloat = 10
                let spacing: CGFloat = 9
                let rowHeight: CGFloat = 22
                for row in 0..<rowCount {
                    let y = CGFloat(28 + row) * rowHeight
                    let lanes = row % 3
                    let x = inset + CGFloat(lanes) * spacing
                    context.fill(Path(ellipseIn: CGRect(x: x - 2, y: y - 2, width: 4, height: 4)),
                                 with: .color(theme.accent.opacity(0.85)))
                    if row < rowCount - 1 {
                        var p = Path()
                        p.move(to: CGPoint(x: x, y: y))
                        p.addLine(to: CGPoint(x: x, y: y + rowHeight))
                        context.stroke(p, with: .color(theme.accent.opacity(0.22)), lineWidth: 1)
                    }
                }
                // columns
                for (index, x) in [graphWidth + 10, width - 118, width - 62].enumerated() {
                    let rect = CGRect(x: x, y: 10, width: index == 0 ? 180 : 44, height: 4)
                    context.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(theme.text.opacity(0.14)))
                }
            }
            .frame(width: width, height: 188)

            ForEach(0..<rowCount, id: \.self) { row in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(theme.text.opacity(0.09))
                    .frame(width: 148, height: 5)
                    .offset(x: 76, y: CGFloat(28 + row) * 22 - 2)
            }
        }
    }
}

struct MiniBlockLines: View {
    let theme: Theme
    let count: Int
    let width: CGFloat
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(0..<count, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(theme.text.opacity(index == 0 ? 0.18 : 0.08))
                    .frame(width: index == count - 1 ? width * 0.55 : width, height: 4)
            }
        }
    }
}

struct MiniDiffLines: View {
    let theme: Theme
    let count: Int
    let width: CGFloat
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(0..<count, id: \.self) { index in
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(theme.secondary.opacity(0.25))
                        .frame(width: 12, height: 3)
                    RoundedRectangle(cornerRadius: 1)
                        .fill(index == 3 ? theme.added.opacity(0.35) : (index == 4 ? theme.removed.opacity(0.35) : theme.text.opacity(0.10)))
                        .frame(width: index == 3 || index == 4 ? width * 0.7 : width * Double(0.45 + 0.08 * Double(index % 4)), height: 4)
                }
            }
        }
    }
}

struct HistoryLayoutComparison: View {
    let theme: Theme
    var body: some View {
        ZStack(alignment: .topLeading) {
            theme.background
            Txt(text: "提交历史页：从左右分栏到上下分区", size: 26, weight: .semibold, color: theme.text)
                .offset(x: 40, y: 30)
            Txt(text: "图列从 36 到 140，行高从 78 到 40；差异区保持 1000+ 宽，高度用分栏和专注模式补回。",
                size: 12.5, color: theme.secondary)
                .offset(x: 40, y: 68)

            LayoutWireframePanel(theme: theme, current: true, width: 680)
                .offset(x: 40, y: 110)
            LayoutWireframePanel(theme: theme, current: false, width: 680)
                .offset(x: 720, y: 110)

            HStack(spacing: 12) {
                MetricCard(theme: theme, eyebrow: "图列", value: "36 → 140", detail: "+289%，分支线终于有横向空间", width: 446)
                MetricCard(theme: theme, eyebrow: "行高", value: "78 → 40", detail: "单行表格；作者/时间/哈希变成列", width: 446)
                MetricCard(theme: theme, eyebrow: "差异区", value: "960×555 → 1028×393", detail: "宽 +7%、高 −29%；可拖动或专注补回", width: 446)
            }
            .offset(x: 40, y: 660)

            Text("关键不是“再挤一点”，而是把图列从左侧窄栏里解放出来；代价是差异高度，交给可拖动分栏和“专注差异”解决。")
                .font(.system(size: 10.5))
                .foregroundStyle(theme.secondary)
                .offset(x: 40, y: 800)
        }
        .frame(width: 1440, height: 860)
    }
}

// MARK: - Render

@MainActor
func render(_ view: some View, width: CGFloat, height: CGFloat, to path: String) {
    let renderer = ImageRenderer(content: view.frame(width: width, height: height))
    renderer.scale = 2
    guard let cgImage = renderer.cgImage else {
        print("render failed: \(path)")
        return
    }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    guard let data = rep.representation(using: .png, properties: [:]) else {
        print("encode failed: \(path)")
        return
    }
    let url = URL(fileURLWithPath: path)
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    do {
        try data.write(to: url)
        print("wrote \(path) \(cgImage.width)x\(cgImage.height)")
    } catch {
        print("write failed: \(error)")
    }
}

let outputDirectory = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "docs/design/history-graph-2026-11-23"
let denseOutputDirectory = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "docs/design/history-density-2026-11-23"
let comfortOutputDirectory = CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "docs/design/history-comfort-2026-11-23"
let redesignOutputDirectory = CommandLine.arguments.count > 4 ? CommandLine.arguments[4] : "docs/design/history-redesign-2026-11-23"
let rows = GraphLayout.rows(for: commits)

_ = NSApplication.shared
MainActor.assumeIsolated {
    render(AppWindow(theme: .light, graphRows: rows),
           width: 1440, height: 963, to: "\(outputDirectory)/history-graph-light.png")
    render(AppWindow(theme: .dark, graphRows: rows),
           width: 1440, height: 963, to: "\(outputDirectory)/history-graph-dark.png")
    render(GraphDetailSheet(theme: .light, rows: rows),
           width: 1440, height: 960, to: "\(outputDirectory)/graph-detail.png")

    render(DenseAppWindow(theme: .light, graphRows: rows),
           width: 1440, height: 963, to: "\(denseOutputDirectory)/history-dense-light.png")
    render(DenseAppWindow(theme: .dark, graphRows: rows),
           width: 1440, height: 963, to: "\(denseOutputDirectory)/history-dense-dark.png")
    render(DensityComparisonSheet(theme: .light, rows: rows),
           width: 1440, height: 960, to: "\(denseOutputDirectory)/density-comparison.png")

    render(DenseAppWindow(theme: .light, graphRows: rows, style: .comfortable),
           width: 1440, height: 963, to: "\(comfortOutputDirectory)/history-comfort-light.png")
    render(DenseAppWindow(theme: .dark, graphRows: rows, style: .comfortable),
           width: 1440, height: 963, to: "\(comfortOutputDirectory)/history-comfort-dark.png")
    render(DensityComparisonThreeWay(theme: .light, rows: rows),
           width: 1440, height: 960, to: "\(comfortOutputDirectory)/density-three-way.png")

    render(RedesignHistoryWindow(theme: .light, graphRows: rows),
           width: 1440, height: 963, to: "\(redesignOutputDirectory)/history-redesign-light.png")
    render(RedesignHistoryWindow(theme: .dark, graphRows: rows),
           width: 1440, height: 963, to: "\(redesignOutputDirectory)/history-redesign-dark.png")
    render(HistoryLayoutComparison(theme: .light),
           width: 1440, height: 860, to: "\(redesignOutputDirectory)/history-layout-comparison.png")
}
