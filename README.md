# 装机行情监测台 / PC Build Price Watchtower

一套零依赖、可离线运行的装机行情监测工具：**目标配置 + 预算硬锁 + 带出处价格 + 可视化看板 + macOS 桌面挂件**。
A zero-dependency, offline-capable PC build price monitor: **one target build + hard budget cap + sourced prices + visual dashboard + macOS desktop widget**.

![中英双语文图使用教程 / Bilingual visual guide](使用教程-中英双语.jpg)

> ↓ 点击图片可放大查看完整教程 / Click the image to zoom in on the full guide

---

## 快速开始 / Quick Start

直接在浏览器打开 `周报看板.html` 或 `桌面小组件.html`，无需安装、无需联网、无需构建。
Open `周报看板.html` (dashboard) or `桌面小组件.html` (widget) directly in a browser — no install, no network, no build step.

顶栏的 **中 / EN** 按钮切换语言，选择会保存在本地（`localStorage`），下次打开自动沿用。
Use the **中 / EN** switch in the header to change language; the choice is saved locally and restored on next open.

> 语言切换只改变界面文案，不会改动任何价格数据或配置逻辑。
> Language switching only changes UI text — price data and configuration logic are untouched.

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
