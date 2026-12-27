# RepHub UI 优化验收记录（50 条清单）

日期：2026-11-24。分支：`fix/ui-polish-2026-11`（基于 `main` 的 `6330fe2`）。仅本地提交，未推送；未对任何真实仓库执行写操作。

## 提交序列

| 提交 | 内容 |
| --- | --- |
| `3bd11c8` | 第一批：blame 交叉主题底色（P1）；进度面板弹性高度 + 迁移/操作进度页 ScrollView，取消可达 |
| `25eb730` | 第二批：忽略规则预览滚动；SVN 名称列自适应 + 表头对齐；冲突/按块/迁移 sheet 屏幕自适应；嵌套分栏下限联动；初始化结果页滚动；认证标签列宽统一 |
| `485447c` | 第三批：获取完成页按钮贴右；历史卡左缘统一；差异表头对齐；blame 搜索框同高；AI 代码块圆角裁切/复制命中区/行距一致；占位符对齐；搁置页基线/暖灰底/分栏控件；AI 行按钮无效字号移除 |
| `6a77928` | 第四批：作者通讯录死按钮；最近列表实测高度；工具栏分支名预算；传输状态单行稳定 |
| `28c9338` | 第五批：提交图语义重构（设计稿 P0+P1）——颜色身份、贝塞尔、节点语义、HEAD/选中环、6 轨窗口、分支胶囊、分页/宽度稳定、行高自适应 |
| `6cbe86e` | 第六批：P3 清扫——warning 调色板、对比度、help 兜底、命中区、控件统一、圆角嵌套、行号尺换行符、滚动条自动隐藏等 |
| `7592e3f` | 收尾：操作结果 help、继续迁移关闭按钮、分段选项单行、提示卡内边距统一 |
| `3bbfeb9` | 图胶囊与日期改可压缩，窄列表不溢出（自查发现） |
| `9ae5c1c` | 辅助：测试夹具读取端自带 git 身份（修复与 UI 无关的既有环境缺口） |

## 清单覆盖（对应 2026-11-23 审查报告编号）

- 一、可读性/操作受阻 #1–#8：全部完成。
- 二、错位 #9–#19：全部完成（#13 节点对齐随第五批落地）。
- 三、跳动/不稳定 #20–#25：全部完成（#20/#21 随第五批）。
- 四、提交图语义 #26–#33：全部完成，按 `docs/design/history-graph-2026-11-23/README.md` 克制线稿落地。
- 五、P3 一致性：硬编码颜色、静默截断 help、命中区、系统控件混入、圆角嵌套、主题预览保真、代码注释对比度、行号尺特殊换行符、恒显滚动条、blame 行号列宽、迁移树长名溢出、ErrorStrip 圆角、搁置白底等均已完成。

## 设计决策与接受的差异

1. 提交图行高采用自适应（minHeight 76／紧凑 92），保留两行摘要能力；节点对齐摘要首行（nodeY 18.5）。
2. 分支胶囊每行最多 2 个（紧凑 1 个）+ "+N"，中性底 + 翡翠图标，不随轨道色。
3. 溢出提示保留列表上方一次性导航栏（设计稿建议收进栏头，现有栏已满足"不逐行画箭头"，交互与无障碍完整）。
4. 筛选/搜索降级仍不画跨行连接，但圆点按缓存的轨道身份着色；图列宽度用缓存轨道总数，切换时不塌缩。
5. 嵌套滚动区域（获取页最近地址 96pt、管理页暂存 220pt、操作结果 issues/文件/详情、按块提交逐 hunk 横滚）保留有界内滚——这是刻意的空间约束，macOS 原生处理滚轮归属；未改为无界以免撑破弹窗。
6. 设置页（AI 与场景）沿用系统语义色（.secondary/.tint 及状态 .green/.orange），与系统 Form 风格一致；应用内视图的警示色已统一走 `AppPalette.warning`。
7. 作者映射编辑器的密集表格行保留 `.roundedBorder` 输入框（表格语境）；向导/表单搜索框已统一 WorkbenchSearchField。
8. 提交说明占位符垂直对齐按 TextEditor 系统内边距约 5pt 估算（top 11），如需像素级复核可在实机微调。

## 验证

- 每批 `swift build` 通过（Xcode 27.2 工具链）。
- 定向回归：TransferProgress（Git/SVN/UI）、DesignSystem、AppearanceStore、SplitLayout、GitGraphLayout（12 项含新增颜色身份/合并/HEAD/6 轨上限）、HistoryFilter、AIRun、AICodeOutput、RevisionMessage、RepositoryAcquisition、MigrationAuthorDirectory、RecentRepository 等全部通过。
- 第五批后完整跑 `RepHubUITests` + `DesignSystemTests`：全部通过（含 46 项 Swift Testing + 全部 XCTest 套件）。
- 全量 `swift test`（第一轮，`/tmp/rephub-test-full2.log`）：309 项 XCTest 全过；Swift Testing  only 2 项失败，均为 `git: Author identity unknown`——夹具只在写入端配置身份，读取端提交依赖本机全局 git 配置，属既有环境缺口，与本次 UI 改动无关（失败目标 GitAdapterTests 未被本次修改触及）。
- 夹具修复后定向复跑 GitInspectionTests/GitHistoryTests：6 项全过。
- **最终全量 `swift test` 全绿**（`/tmp/rephub-test-full3.log`，退出码 0）：309 项 XCTest（SVNAdapter/RepHubUI/GitAdapter/Core/AICore/AIAdapters）+ 329 项 Swift Testing（含 IntegrationTests 70 项）全部通过，零失败。
- 实机查看：`scripts/build-app.sh debug` 已生成 `build/RepHub.app`（含签名），可直接打开核对提交图、blame 交叉主题与各弹窗。

## 环境备注

- 本机原活动工具链为 CommandLineTools，其 27.2 SDK 缺 SwiftUI 宏插件导致默认 `swift build` 失败；已 `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` 并同意 Xcode 许可，默认构建恢复。
- 未跟踪的设计稿目录与渲染脚本保持原样，未纳入提交。
