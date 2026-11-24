import Foundation
import SwiftUI
import VersionControlCore

/// 6 色低饱和轨道调色板（设计稿 §3.1）。颜色令牌跟随轨道身份，绝不按轨道序号取色；
/// 超过 6 条轨道时令牌取模 6 复用，而不是继续加色。
enum GraphLanePalette {
    static let count = 6

    static func color(_ token: Int, isDark: Bool) -> Color {
        // 浅色：翡翠／薰衣草／黛蓝／陶土／梅紫／橄榄；深色整体提亮、降饱和。
        let hexes: [UInt32] = isDark
            ? [0x5FB695, 0xA99BD1, 0x7EA6C4, 0xCE9479, 0xC08AA8, 0xA3AE7C]
            : [0x2C8266, 0x7A6CA6, 0x4E7292, 0xA46850, 0x8B5C7A, 0x6C754B]
        let index = ((token % count) + count) % count
        let hex = hexes[index]
        return Color(red: Double((hex >> 16) & 0xFF) / 255,
                     green: Double((hex >> 8) & 0xFF) / 255,
                     blue: Double(hex & 0xFF) / 255)
    }
}

/// 将按拓扑顺序读取的 Git 提交转换为每一行可绘制的 lane；不为 SVN 调用。
enum GitGraphLayout {
    /// 轨道携带稳定颜色令牌：创建时分配，随轨道移动，轨道左右移动时颜色不变。
    struct Lane: Sendable {
        var id: String
        var color: Int
    }

    struct Row: Sendable {
        let currentLane: Int
        let incomingLaneCount: Int
        let parentLanes: [Int]
        let passThrough: [(source: Int, target: Int)]
        let laneCount: Int
        let hasIncomingCurrent: Bool
        let parentCount: Int
        let outgoingLaneIDs: [String]
        let currentColor: Int
        /// 与 parentLanes 平行：每个父提交所在轨道的颜色令牌。
        let parentColors: [Int]
        /// 与 passThrough 平行：取源轨道的颜色令牌。
        let passThroughColors: [Int]
        let isMerge: Bool
        let isHead: Bool
    }

    static func rows(for revisions: [Revision], headID: String? = nil, isCancelled: () -> Bool = { false }) -> [Row] {
        var lanes: [Lane] = []
        var lastColor = -1
        var rows: [Row] = []
        rows.reserveCapacity(revisions.count)

        // 从 lastColor+1 起环形查找当前活动轨道未使用的最小色号；全被占用时顺延取下一色号。
        func nextColor(avoiding used: [Int]) -> Int {
            for step in 1...GraphLanePalette.count {
                let candidate = (lastColor + step) % GraphLanePalette.count
                if !used.contains(candidate) {
                    lastColor = candidate
                    return candidate
                }
            }
            lastColor = (lastColor + 1) % GraphLanePalette.count
            return lastColor
        }

        for revision in revisions {
            guard !isCancelled() else { return [] }
            let existingLane = lanes.firstIndex(where: { $0.id == revision.id })
            if existingLane == nil {
                // 与已有分支无父子关系的提交放到尾部，保持已有 lane 的位置。
                lanes.append(Lane(id: revision.id, color: nextColor(avoiding: lanes.map(\.color))))
            }
            let currentLane = lanes.firstIndex(where: { $0.id == revision.id }) ?? 0
            let currentColor = lanes[currentLane].color
            let incomingLanes = lanes

            var nextLanes = incomingLanes
            nextLanes.remove(at: currentLane)
            var insertionIndex = currentLane
            for (parentIndex, parent) in revision.parents.enumerated() where !nextLanes.contains(where: { $0.id == parent }) {
                // 第一父继承当前轨道颜色；额外父取未使用色号；已在其他轨道等待的父保留原轨道颜色。
                let color = parentIndex == 0 ? currentColor : nextColor(avoiding: nextLanes.map(\.color))
                nextLanes.insert(Lane(id: parent, color: color), at: min(insertionIndex, nextLanes.count))
                insertionIndex += 1
            }

            let parentLanes = revision.parents.compactMap { parent in nextLanes.firstIndex(where: { $0.id == parent }) }
            let parentColors = revision.parents.compactMap { parent in nextLanes.first(where: { $0.id == parent })?.color }
            let passThrough: [(source: Int, target: Int)] = incomingLanes.enumerated().compactMap { index, lane in
                guard lane.id != revision.id, let target = nextLanes.firstIndex(where: { $0.id == lane.id }) else { return nil }
                return (source: index, target: target)
            }
            let row = Row(
                currentLane: currentLane,
                incomingLaneCount: incomingLanes.count,
                parentLanes: parentLanes,
                passThrough: passThrough,
                laneCount: max(incomingLanes.count, nextLanes.count),
                hasIncomingCurrent: existingLane != nil,
                parentCount: revision.parents.count,
                outgoingLaneIDs: nextLanes.map(\.id),
                currentColor: currentColor,
                parentColors: parentColors,
                passThroughColors: passThrough.map { incomingLanes[$0.source].color },
                isMerge: revision.parents.count >= 2,
                isHead: revision.id == headID
            )
            lanes = nextLanes
            rows.append(row)
        }
        return rows
    }
}

/// 图谱保留真实轨道间距，通过共享视口查看超出的轨道，避免挤压提交摘要或把多条线重叠成一条。
struct HistoryGraphViewport {
    static let laneSpacing: CGFloat = 12
    static let inset: CGFloat = 14
    let totalLanes: Int
    let visibleLanes: Int
    let firstLane: Int
    var maximumFirstLane: Int { max(0, totalLanes - visibleLanes) }
    var hasOverflow: Bool { totalLanes > visibleLanes }
    var width: CGFloat { max(28, CGFloat(visibleLanes - 1) * Self.laneSpacing + Self.inset * 2) }

    init(totalLanes: Int, availableWidth: CGFloat, requestedFirstLane: Int = 0) {
        self.totalLanes = max(1, totalLanes)
        // 列表再宽也最多占六条轨道（88pt）；窄列表给提交文字保留至少约八成空间。
        let budget = min(88, max(28, availableWidth * 0.2))
        visibleLanes = min(self.totalLanes, max(2, Int((budget - Self.inset * 2) / Self.laneSpacing) + 1))
        firstLane = min(max(0, requestedFirstLane), max(0, self.totalLanes - visibleLanes))
    }

    func x(for lane: Int) -> CGFloat { CGFloat(lane - firstLane) * Self.laneSpacing + Self.inset }
    func contains(_ lane: Int) -> Bool { lane >= firstLane && lane < firstLane + visibleLanes }
}
