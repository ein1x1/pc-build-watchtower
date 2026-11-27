import Cocoa
import WebKit

// 顶部拖动条：原生 NSView 直接接收鼠标事件，不经过 WKWebView（网页层会吞掉 mouseDown）
class DragBarView: NSView {
    weak var app: AppDelegate?

    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
        app?.savePosition()
        app?.snapToEdgeIfNeeded()
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(calibratedWhite: 0.078, alpha: 1).setFill()
        NSBezierPath(rect: bounds).fill()
        NSColor(calibratedWhite: 0.18, alpha: 1).setStroke()
        let sep = NSBezierPath()
        sep.lineWidth = 1
        sep.move(to: NSPoint(x: 0, y: bounds.minY + 0.5))
        sep.line(to: NSPoint(x: bounds.width, y: bounds.minY + 0.5))
        sep.stroke()
        NSColor(calibratedWhite: 0.62, alpha: 0.8).setFill()
        let sw: CGFloat = 13, sh: CGFloat = 2, gap: CGFloat = 4
        let x0 = bounds.midX - (sw * 3 + gap * 2) / 2
        let y = bounds.midY - sh / 2
        for i in 0..<3 {
            NSBezierPath(roundedRect: NSRect(x: x0 + CGFloat(i) * (sw + gap), y: y,
                                             width: sw, height: sh),
                         xRadius: 1, yRadius: 1).fill()
        }
    }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
}

class WidgetMessageHandler: NSObject, WKScriptMessageHandler {
    weak var app: AppDelegate?
    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        if message.name == "closeWidget" {
            app?.hideWidget()
        } else if message.name == "exportMd",
                  let parts = message.body as? [String], parts.count == 2 {
            app?.exportMarkdown(filename: parts[0], content: parts[1])
        } else if message.name == "resizeWidget",
                  let dict = message.body as? [String: Any] {
            let w = (dict["width"] as? NSNumber)?.doubleValue ?? 360
            let h = (dict["height"] as? NSNumber)?.doubleValue ?? 520
            app?.resizeWebContent(width: CGFloat(w), height: CGFloat(h))
        }
    }
}

class NavDelegate: NSObject, WKNavigationDelegate {
    weak var app: AppDelegate?
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        webView.evaluateJavaScript("document.querySelector('.widget').getBoundingClientRect().height") { [weak self] result, _ in
            guard let h = result as? CGFloat, h > 100 else { return }
            self?.app?.finishSetup(naturalHeight: h)
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var web: WKWebView!
    var container: NSVisualEffectView!
    var statusItem: NSStatusItem!
    var navDelegate = NavDelegate()
    var msgHandler = WidgetMessageHandler()
    var topItem: NSMenuItem!
    var deskItem: NSMenuItem!
    var opacityItem: NSMenuItem!
    var snapItem: NSMenuItem!

    let baseWidth: CGFloat = 360
    let barHeight: CGFloat = 28
    var naturalHeight: CGFloat = 491
    var targetOpacity: CGFloat = 1
    private var didSetup = false

    var htmlURL: URL {
        if let bundled = Bundle.main.url(forResource: "桌面小组件", withExtension: "html") {
            return bundled
        }
        return URL(fileURLWithPath: NSHomeDirectory() + "/Downloads/装机行情监测/桌面小组件.html")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "chart.line.uptrend.xyaxis",
                                   accessibilityDescription: "装机行情挂件")
            button.toolTip = "装机行情挂件（顶部拖动）"
        }
        let menu = NSMenu()
        let hint = NSMenuItem(title: "顶部拖动 · 三档尺寸", action: nil, keyEquivalent: "")
        hint.isEnabled = false
        menu.addItem(hint)
        menu.addItem(NSMenuItem.separator())
        let show = NSMenuItem(title: "显示 / 隐藏挂件", action: #selector(toggle), keyEquivalent: "h")
        show.target = self
        menu.addItem(show)
        let reset = NSMenuItem(title: "恢复默认位置", action: #selector(resetPosition), keyEquivalent: "0")
        reset.target = self
        menu.addItem(reset)
        menu.addItem(NSMenuItem.separator())
        opacityItem = NSMenuItem(title: "透明度", action: #selector(cycleOpacity), keyEquivalent: "")
        opacityItem.target = self
        menu.addItem(opacityItem)
        snapItem = NSMenuItem(title: "自动贴边", action: #selector(toggleSnap), keyEquivalent: "")
        snapItem.target = self
        menu.addItem(snapItem)
        topItem = NSMenuItem(title: "浮在窗口之上", action: #selector(setFloating), keyEquivalent: "")
        topItem.target = self
        menu.addItem(topItem)
        deskItem = NSMenuItem(title: "贴到桌面（被窗口遮挡）", action: #selector(setDesktop), keyEquivalent: "")
        deskItem.target = self
        menu.addItem(deskItem)
        menu.addItem(NSMenuItem.separator())
        let quit = NSMenuItem(title: "退出", action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        statusItem.menu = menu

        let W = baseWidth, H: CGFloat = 560
        // 原生毛玻璃容器：网页透明绘制，材质由 NSVisualEffectView 提供
        container = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: W, height: H))
        container.material = .hudWindow
        container.blendingMode = .behindWindow
        container.state = .active
        container.wantsLayer = true
        container.layer?.cornerRadius = 18
        container.layer?.masksToBounds = true

        msgHandler.app = self
        let config = WKWebViewConfiguration()
        config.userContentController.add(msgHandler, name: "closeWidget")
        config.userContentController.add(msgHandler, name: "exportMd")
        config.userContentController.add(msgHandler, name: "resizeWidget")
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        web = WKWebView(frame: NSRect(x: 0, y: 0, width: W, height: H - barHeight),
                        configuration: config)
        web.navigationDelegate = navDelegate
        navDelegate.app = self
        web.setValue(false, forKey: "drawsBackground")
        web.enclosingScrollView?.hasVerticalScroller = false
        web.enclosingScrollView?.hasHorizontalScroller = false
        web.autoresizingMask = [.width, .height, .minYMargin]
        let url = htmlURL
        web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())

        let bar = DragBarView(frame: NSRect(x: 0, y: H - barHeight, width: W, height: barHeight))
        bar.app = self
        bar.autoresizingMask = [.width, .minYMargin]

        // 添加顺序：网页在下，拖动条在上，保证事件先到原生拖动条
        container.addSubview(web)
        container.addSubview(bar)

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: W, height: H),
                          styleMask: [.borderless],
                          backing: .buffered, defer: false)
        window.contentView = container
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let savedOpacity = UserDefaults.standard.double(forKey: "AIWidgetOpacity")
        targetOpacity = savedOpacity > 0 ? CGFloat(savedOpacity) : 1
        window.alphaValue = targetOpacity
        refreshMenuState()
    }

    func finishSetup(naturalHeight h: CGFloat) {
        guard !didSetup else { return }
        didSetup = true
        naturalHeight = h + 2
        let d = UserDefaults.standard
        window.setContentSize(NSSize(width: baseWidth, height: naturalHeight + barHeight))

        let x = d.double(forKey: "AIWidgetX"), y = d.double(forKey: "AIWidgetY")
        if x != 0 || y != 0 {
            if let screen = NSScreen.main {
                let r = screen.visibleFrame
                let px = min(max(CGFloat(x), r.minX), max(r.minX, r.maxX - window.frame.width))
                let py = min(max(CGFloat(y), r.minY), max(r.minY, r.maxY - window.frame.height))
                window.setFrameOrigin(NSPoint(x: px, y: py))
            }
        } else {
            placeRight()
        }
        window.orderFrontRegardless()
    }

    // 网页三档尺寸 → 原生窗口尺寸；保持左上角位置不变
    func resizeWebContent(width: CGFloat, height: CGFloat) {
        let w = min(max(width, 280), 480)
        let h = min(max(height + barHeight, 150), 900)
        let old = window.frame
        window.setContentSize(NSSize(width: w, height: h))
        window.setFrameOrigin(NSPoint(x: old.origin.x, y: old.origin.y + old.height - h))
        snapToEdgeIfNeeded()
    }

    func placeRight() {
        guard let screen = NSScreen.main else { return }
        let r = screen.visibleFrame
        let x = r.maxX - window.frame.width - 20
        let y = r.minY + max(80, (r.height - window.frame.height) * 0.42)
        window.setFrameOrigin(NSPoint(x: x, y: y))
    }

    func savePosition() {
        let d = UserDefaults.standard
        d.set(Double(window.frame.origin.x), forKey: "AIWidgetX")
        d.set(Double(window.frame.origin.y), forKey: "AIWidgetY")
    }

    @objc func snapToEdgeIfNeeded() {
        guard UserDefaults.standard.bool(forKey: "AIWidgetSnap"),
              let screen = NSScreen.main else { return }
        let r = screen.visibleFrame
        var f = window.frame
        let gap: CGFloat = 20, threshold: CGFloat = 28
        if abs(f.minX - r.minX) < threshold { f.origin.x = r.minX + gap }
        else if abs(r.maxX - f.maxX) < threshold { f.origin.x = r.maxX - f.width - gap }
        if abs(r.maxY - f.maxY) < threshold { f.origin.y = r.maxY - f.height - gap }
        else if abs(f.minY - r.minY) < threshold { f.origin.y = r.minY + gap }
        window.setFrameOrigin(f.origin)
        savePosition()
    }

    @objc func toggleSnap() {
        let on = !UserDefaults.standard.bool(forKey: "AIWidgetSnap")
        UserDefaults.standard.set(on, forKey: "AIWidgetSnap")
        refreshMenuState()
        if on { snapToEdgeIfNeeded() }
    }

    @objc func cycleOpacity() {
        let steps: [CGFloat] = [1, 0.92, 0.84, 0.76]
        let idx = steps.firstIndex { abs($0 - targetOpacity) < 0.01 } ?? 0
        targetOpacity = steps[(idx + 1) % steps.count]
        UserDefaults.standard.set(Double(targetOpacity), forKey: "AIWidgetOpacity")
        if window.isVisible { window.alphaValue = targetOpacity }
        refreshMenuState()
    }

    @objc func toggle() {
        if window.isVisible { hideWidget() } else { showWidget() }
    }

    func showWidget() {
        window.alphaValue = 0
        window.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            window.animator().alphaValue = targetOpacity
        }
    }

    func hideWidget() {
        guard window.isVisible else { return }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.16
            window.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self = self else { return }
            self.window.orderOut(nil)
            self.window.alphaValue = self.targetOpacity
        })
    }

    func exportMarkdown(filename: String, content: String) {
        let fileManager = FileManager.default
        let dir = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Downloads/装机行情监测/配置导出", isDirectory: true)
        var message = ""
        do {
            try fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
            let fileURL = dir.appendingPathComponent(filename)
            try ("\u{FEFF}" + content).write(to: fileURL, atomically: true, encoding: .utf8)
            message = fileURL.path
        } catch {
            message = "导出失败：\(error.localizedDescription)"
        }
        let escaped = message
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "'", with: "\\'")
            .replacingOccurrences(of: "\n", with: "\\n")
        web?.evaluateJavaScript("if(window.pcbExportResult) window.pcbExportResult('\(escaped)')",
                                completionHandler: nil)
    }

    @objc func resetPosition() {
        let d = UserDefaults.standard
        d.removeObject(forKey: "AIWidgetX")
        d.removeObject(forKey: "AIWidgetY")
        placeRight()
    }

    @objc func setFloating() {
        window.level = .floating
        window.orderFrontRegardless()
        refreshMenuState()
    }

    @objc func setDesktop() {
        let desktopLevel = CGWindowLevelForKey(.desktopWindow)
        window.level = NSWindow.Level(rawValue: Int(desktopLevel))
        window.orderFrontRegardless()
        refreshMenuState()
    }

    func refreshMenuState() {
        topItem.state = window.level == .floating ? .on : .off
        deskItem.state = window.level == .floating ? .off : .on
        opacityItem.title = String(format: "透明度 · %d%%", Int(targetOpacity * 100))
        snapItem.state = UserDefaults.standard.bool(forKey: "AIWidgetSnap") ? .on : .off
    }

    @objc func quitApp() { NSApplication.shared.terminate(nil) }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
