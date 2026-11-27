# 装机行情原生小组件（WidgetKit）

这是给 macOS 桌面／通知中心准备的**只读摘要卡片**，和现有的「装机行情挂件.app」不是同一个东西。

## 能力分工

| 形态 | 能做什么 | 不能做什么 |
| --- | --- | --- |
| 原生 WidgetKit 小组件 | 显示总价、预算、差额、状态、三大件走势；点击打开完整看板；小／中／大三种尺寸 | 不能放一键装机、进阶生成、刷新、导出 MD 等按钮；不能任意拖拽缩放；不能嵌 WKWebView |
| 现有 AppKit 悬浮窗 | 完整按钮、配置修改、刷新、导出 MD、拖拽、层级切换 | 不是系统小组件，不能出现在通知中心桌面小组件区 |

原始数据在 `../价格序列.json`。原生小组件运行在沙盒里，不能直接读 Downloads，必须用同步脚本把数据写进 App Group 共享容器。

## 文件说明

- `SharedWidgetData.swift`：数据模型与 App Group 读取。App Group ID 为 `group.com.workbuddy.pcbuild`。
- `PCBuildWidget.swift`：时间线、三种尺寸视图、走势图、点击打开看板。
- `同步小组件数据.py`：把价格序列 JSON 转成 WidgetKit 可读取的紧凑载荷。
- `同步小组件数据.command`：双击运行的包装脚本，带系统通知。
- `com.workbuddy.pcbuild.widgetsync.plist`：每天 08:35 自动同步的 LaunchAgent。
- `PCBuildWidgetData.json`：本机副本，用来检查同步结果；小组件真正读的是 App Group 容器里的同名文件。

## 接入步骤（需要完整 Xcode）

当前机器只有 Command Line Tools，没有完整 Xcode，所以源码已生成并通过语法检查，但**无法在这里编译安装 WidgetKit 扩展**。请在有 Xcode 的机器上做一次：

1. Xcode → Create a new project → macOS → App，产品名随意，例如 `PCBuildMonitor`。
2. File → New → Target → Widget Extension，名称 `PCBuildWidget`，不要勾选 Include Configuration Intent。
3. 给 **App 主 target** 和 **Widget Extension target** 都添加 Capability：App Groups，勾选 `group.com.workbuddy.pcbuild`。两个 target 必须一致，否则小组件读不到数据。
4. 先删除 Xcode 新建 Widget Extension 时自动生成的那个模板 Swift 文件（通常叫 `PCBuildWidget.swift` 或 `Widget.swift`），否则会和交付文件里的 `@main` / 类型名冲突。再把 `SharedWidgetData.swift` 和 `PCBuildWidget.swift` 拖进 Widget Extension 目录，Target Membership 只勾 Widget Extension，不要勾主 App。
5. 先双击运行 `同步小组件数据.command`，确认提示「原生小组件数据已刷新」。如果用脚本生成环境运行，会因系统沙盒无法创建 `~/Library/Group Containers/...`，属于正常现象；必须从 Finder 双击运行。
6. 先选主 App scheme 按 Cmd+R 跑一次，让系统识别宿主 App；再选 Widget Extension scheme 按 Cmd+R 运行一次，然后在桌面或通知中心编辑小组件，选择「装机行情」。
7. 点击小组件会打开同步脚本写入的 `周报看板.html` 本机路径。如果沙盒拦截 file URL，换成自定义 URL Scheme 并在主 App 里处理即可。

如果要改 App Group ID，必须同时改两处：`SharedWidgetData.swift` 里的 `suiteName`，以及 `同步小组件数据.py` 里的 `GROUP_ID`。

## 自动刷新

已有每日 08:30 的行情刷新任务负责更新 `价格序列.json`。原生小组件只需要把新数据搬进共享容器：

plist 里含绝对路径，安装前先把两处 `替换为你的项目目录` 改成你克隆项目后的实际路径（脚本路径和日志路径）：

```bash
# 把下面的 /path/to/装机行情监测 换成你的实际项目目录
sed -i '' 's|/替换为你的项目目录|/path/to/装机行情监测|g' 原生小组件/com.workbuddy.pcbuild.widgetsync.plist
cp 原生小组件/com.workbuddy.pcbuild.widgetsync.plist ~/Library/LaunchAgents/
launchctl load ~/Library/LaunchAgents/com.workbuddy.pcbuild.widgetsync.plist
```

取消自动刷新：

```bash
launchctl unload ~/Library/LaunchAgents/com.workbuddy.pcbuild.widgetsync.plist
rm ~/Library/LaunchAgents/com.workbuddy.pcbuild.widgetsync.plist
```

也可以完全不装 LaunchAgent，手动双击 `同步小组件数据.command`。

小组件本身的时间线设为每日 08:35 后首次更新，和系统 WidgetKit 的实际刷新调度共同生效；它显示的是**已查证快照，不是实时成交价**。

## 数据口径

- 整机总价 = 显卡 + 内存 + SSD + 固定项，当前 ¥16,801。
- 预算硬锁 ¥15,000，差额 ¥1,801，状态「未达成」。
- 默认显卡为技嘉 雪鹰 AERO OC 5060Ti 16G，参考价 ¥7,399；商品页常卖价 ¥4,799、史低 ¥4,599，口径不同，不混用。
- 涨跌是历史序列最后两点之差；口径不同的序列只作方向示意，不冒充连续成交价。
- 达标不等于必须出手。
