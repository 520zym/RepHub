# RepHub 第五版 · 原生语法工作台

日期：2026-11-25。状态：**设计稿，待确认**。信息架构沿用第三版（待提交／全部文件／提交历史三视图、底部提交区、全宽历史表 + 下方详情），这一版换**语法**：从网页语法换成 macOS 语法。不修改 Swift / SwiftUI 生产界面，不运行版本控制命令，不发送代码。

交付：[HTML 原型](<index.html>) · 截图 [待提交](<changes.png>) [全部文件](<files.png>) [历史](<history.png>) · [交互回归](<verify.cjs>) · [客观度量](<audit.cjs>)

## 0. 为什么有这一版

v4 修完表面与密度后实看仍"奇怪"。换严格视角诊断，结论是整体语法问题，不是细节：

- 假红绿灯贴在内容色条上 = 网页 header，不是 NSWindow；
- 悬浮胶囊分段、三层横条堆叠、底部三段状态条 = 网页 IA；
- 差异底色限宽后"内容柱浮在空画布中央"，右侧 ~40% 死白——没有真实 Mac 工具这样渲染差异；
- 控件圆角、按钮语法、间距节奏全是 web 默认。

v4 的"限宽底色"恰恰是浮柱感的来源，本版**撤回**，改满宽行底色（长行横滚，Xcode / GitHub Desktop 语法）。

## 1. 原生语法清单

| 项 | v4（网页语法） | v5（macOS 语法） |
|---|---|---|
| 窗框 | 无，满屏网页 | 真实窗口：圆角 + 阴影 + 标题栏（真红绿灯 + 居中文档标题），工具栏在标题栏下（Xcode 双行式） |
| 侧栏 | 暖灰块、直角选中 | 源列表：内缩圆角选中、组标题、13px 系统字，无线框 |
| 差异 | 限宽底色、22px 行 | 满宽行底色（含行号列）、20px 行、符号列恒在、长行横滚 |
| 分段控件 | 悬浮胶囊带阴影 | 贴边 flush 分段，小圆角 |
| 命令 | 一排等权 ghost 按钮 | 成组 + separator，图标按钮与文字按钮分语法 |
| 历史表 | 34px 行 + 左条选中 | 30px 行、满宽表格选中（无左条）、表头靠底色区分 |
| 状态条 | 底部三段 | 删除；文件编码信息收进内容底栏，上游警告走对话框/提示 |
| 冗余 IA | 顶部分段 + 侧栏标题 + 侧栏分段三处重复 | 侧栏分段删除，导航只留顶部一处 |
| 字号 | 13.5–14px 正文 | 12.5px 正文 / 11–11.5px 元信息（系统密度） |
| 线框 | 发丝分隔线 everywhere | **零线框**（用户要求）：全部 border 删除，区域只靠背景色阶区分；窗框只留圆角 + 阴影 |

保留：暖灰／柔白／深炭主题（用户确认基准，深炭主按钮不改蓝）、绿色只做强调、提交区可收起、最终核对对话框、AI 滑出检查器、迁移向导、SVN 能力差异、双目标独立草稿、分栏拖动/键盘调整、文件 chip 带。零线框后弱边界用色阶补：diffbar #efece5、分段轨道 #dcd8cc、激活段加粗——不加线。

## 2. 客观验证（浏览器实测）

`verify.cjs` 全过：勾选保留、并排/统一、提交草稿与确认、双目标、AI、历史搜索、chip 切换、分栏键盘调整、SVN 语义、迁移三步、1440/1292/1024/760 四档宽度三视图无横向溢出；零 pageerror、零外部请求。

`audit.cjs`：

- chrome：lightsInTitlebar true、noLightsInToolbar true、noStatusBar true。
- 差异：signColumnAlways / codeStartAligned / tintFullWidth 全 true；rowH 20；底色右缘 = 滚动区右缘（1419）。
- 历史：tableW = mainW = 1440，rowH 30，fileChips 2。
- 选中 ≠ 差异绿；对比度 12 组全 ≥ 4.5；溢出 12 组全 false。

视觉核对（视觉模型，严格原生视角）：待提交 ~9/10、历史 ~8.5–9/10，"convincingly a real macOS app window"。

运行：

```sh
PLAYWRIGHT_MODULE=/path/to/playwright-core BROWSER_EXECUTABLE=/path/to/chromium \
  node docs/design/workbench-layout-v5-2026-11-25/verify.cjs
```

## 3. 接受的差异

- 标题栏 + 工具栏双行（Xcode 式），非 single-row unified；两者皆原生合法。
- 工具栏内保留仓库入口（项目菜单是 AGENTS.md 要求），不视为 web 习惯。
- 侧栏选中用中性灰而非系统强调色：与差异绿解耦是刻意决策（v4 起）。
- 分栏把手保留可见 grip：可发现性优先，正式 SwiftUI 用系统 divider 即可。
- 表尾"示例数据"是原型水印，正式实现删除。
- HTML 仍只作流程与视觉讨论参考；正式原生视觉基准不变。

## 4. 下一步

用户确认 v5 后落进 SwiftUI：窗口用系统 titlebar/toolbar（.toolbar + ToolbarItemGroup），侧栏 List/sidebar style，差异满宽行底色 + 恒在符号列，历史 Table 30pt 行，提交区按 Xcode 语法左下可收起。契约模块不动。