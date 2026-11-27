# 装机行情监测台 / PC Build Price Watchtower

一套零依赖、可离线运行的装机行情监测工具：**目标配置 + 预算硬锁 + 带出处价格 + 可视化看板 + macOS 桌面挂件**。
A zero-dependency, offline-capable PC build price monitor: **one target build + hard budget cap + sourced prices + visual dashboard + macOS desktop widget**.

![中英双语文图使用教程 / Bilingual visual guide](使用教程-中英双语.jpg)

> ↓ 点击图片可放大查看完整教程 / Click the image to zoom in on the full guide

---

## 快速开始 / Quick Start

核心看板与挂件是**零依赖 HTML**：任何系统的浏览器直接打开即可，无需安装、无需联网、无需构建。
The dashboard and widget are **zero-dependency HTML**: open them in any browser on any OS — no install, no network, no build step.

### 选择你的路径 / Pick your path

| 你的情况 / Your situation | 一步到位 / Do this |
|---|---|
| 只想看行情（Windows / macOS / Linux 均可） | 下载仓库 → 双击 `周报看板.html` |
| 想要桌面挂件（任意系统） | 双击 `桌面小组件.html`，可拖拽、缩放、切换三档尺寸 |
| macOS 想要原生悬浮窗 | 双击 `装机行情挂件.app`（首次打开见下方 Gatekeeper 提示） |
| macOS 想要系统级 Widget | 需 Xcode 编译，见「克隆后配置」章节 |
| 让 AI agent 帮我配电脑 | 见下方「给 Agent 用户」章节 |

> **只有 `.app` 悬浮窗和 WidgetKit 是 macOS 专属**；`周报看板.html` 和 `桌面小组件.html` 在 Windows / macOS / Linux 上都能用。
> Only the `.app` widget and WidgetKit are macOS-only; the two HTML files work on Windows / macOS / Linux alike.

顶栏的 **中 / EN** 按钮切换语言，选择会保存在本地（`localStorage`），下次打开自动沿用。
Use the **中 / EN** switch in the header to change language; the choice is saved locally and restored on next open.

> 语言切换只改变界面文案，不会改动任何价格数据或配置逻辑。
> Language switching only changes UI text — price data and configuration logic are untouched.

### 下载 / Download

- **克隆仓库 / Clone**：`git clone https://github.com/ein1x1/pc-build-watchtower.git`
- **下载 ZIP**：GitHub 页面 → **Code** → **Download ZIP**
- **只要单个文件 / Single file**：点开文件 → **Raw** → 右键另存为

> **安全提示**：只从官方仓库 `https://github.com/ein1x1/pc-build-watchtower` 获取。本项目没有安装包、没有第三方镜像，也不需要运行任何 `curl | sh` 脚本。
> **Safety**: get files only from the official repo. There are no installers, no third-party mirrors, and no `curl | sh` scripts.

### macOS：首次打开 `.app` 被拦截怎么办 / Gatekeeper

`装机行情挂件.app` 是本机编译、未签名的应用，macOS 首次打开可能提示「无法验证开发者」。任选一种方式解决：

1. 打开 **系统设置 → 隐私与安全性**，找到拦截记录，点 **仍要打开**
2. 或在终端执行 `xattr -cr 装机行情挂件.app`，然后重新双击

> 这不是文件损坏。若仍无法打开，直接用浏览器打开 `桌面小组件.html`——功能一致，且无需签名。
> This is not a corrupted file. If it still won't open, use `桌面小组件.html` in a browser instead — same features, no signing needed.

### 平台差异 / Platform notes

| 平台 / Platform | 看板 / 挂件 HTML | `.app` 悬浮窗 | WidgetKit |
|---|---|---|---|
| Windows | ✅ | ❌ | ❌ |
| macOS | ✅ | ✅ | ✅（需 Xcode） |
| Linux | ✅ | ❌ | ❌ |

### 给 Agent 用户 / For AI agents

这个项目是纯文本、零依赖的，天然适合交给 AI agent（Claude Code、Cursor、WorkBuddy 等）处理：

1. 把仓库地址发给 agent，让它阅读 `README.md` 与 `价格序列.json`
2. 用看板里的 **「一句话装机」** 入口：贴入预算与用途，让 agent 提炼需求并生成目标配置
3. 让 agent 修改 `价格序列.json` 后，重新打开看板即可看到更新

> **铁律**：价格必须有出处，预算硬锁；不允许 agent 估算或编造价格，也不允许自行上调预算。
> **Hard rules**: every price needs a source and the budget is hard-locked; agents must never estimate prices or raise the budget.

## 文件说明 / Files

| 文件 / File | 作用 / Purpose |
|---|---|
| `周报看板.html` | 数据看板：价格折线、成本构成、趋势展望、配置生成与 MD 导出 / Dashboard: price charts, cost breakdown, outlook, config generator, MD export |
| `桌面小组件.html` | 可拖拽缩放的桌面挂件（三档尺寸）/ Draggable, resizable desktop widget (3 sizes) |
| `价格序列.json` | 唯一价格数据源，每日定时快照 / Single source of truth for prices, daily snapshots |
| `DesktopWidget.swift` | macOS AppKit 悬浮窗源码 / macOS AppKit floating-window source |
| `原生小组件/` | WidgetKit 原生小组件源码与同步脚本 / Native WidgetKit source and sync scripts |
| `刷新挂件.command` | 手动刷新价格数据 / Manual price refresh |
| `配置导出/` | 一键导出的目标配置 MD 存档 / Exported target-build MD archive |

## 克隆后配置 / Setup After Cloning

看板和挂件 HTML 是**零依赖**的，直接双击即可用，无需任何配置。原生 WidgetKit 与 LaunchAgent 因为涉及绝对路径，克隆后需做两步替换：

The dashboard and widget HTML files are **zero-dependency** — just double-click to use. Native WidgetKit and LaunchAgent involve absolute paths, so two replacements are needed after cloning:

1. `原生小组件/com.workbuddy.pcbuild.widgetsync.plist` 里的两处 `替换为你的项目目录` 改成你克隆后的实际路径。
   Replace both `替换为你的项目目录` placeholders in the plist with your actual clone path.
2. 双击 `原生小组件/同步小组件数据.command` 生成数据；WidgetKit 读的是 App Group 容器，本地 JSON 只是检查副本。
   Double-click `同步小组件数据.command` to generate data; WidgetKit reads the App Group container, the local JSON is only a verification copy.

`DesktopWidget.swift` 与 `原生小组件/PCBuildWidget.swift` 里的 `~/Downloads/装机行情监测/` 是源码 fallback 路径（优先读 App 包内资源），换成你的目录即可；不编译则无需改动。
The `~/Downloads/装机行情监测/` strings in the Swift sources are fallback paths (bundled resources take priority) — change them to your directory if rebuilding; no change needed otherwise.

## 数据原则 / Data Principles

- **全新正品、正规渠道、官方质保**；排除二手 / 矿卡 / 翻新 / 魔改。
  **New genuine parts, official channels, official warranty** — no used, mining, refurbished or modded cards.
- **预算硬锁 ¥15,000**：可下调，不上调。
  **Hard budget cap ¥15,000**: can decrease, never increase.
- **数据必须有出处**：每项价格带来源与口径；挂牌价不采信为成交价。
  **Every price has a source and basis** — listed prices are not treated as transaction prices.
- **达标 ≠ 必须出手**：只报告是否达标，不替你决定下单。
  **Meeting budget ≠ must buy** — reports status only, never decides for you.
- **不锁型号、不锁品牌、不锁时间**：等待理由是市场机会，不是传闻产品。
  **No locked model, brand or timing** — waiting is based on market opportunity, not rumors.

## 免责声明 / Disclaimer

价格为每日定时查证的公开渠道快照，非实时成交价；实际采购请以当日渠道报价核价。
Prices are daily verified public-channel snapshots, not live transaction prices — verify same-day quotes before purchase.

型号系列名（如「雪鹰」「迫击炮」）在英文界面保留原文，因为它们是商品名，翻译后反而无法检索。
Model series names are kept in Chinese in the English UI because they are product names — translating them would break searchability.
