import Cocoa
import ApplicationServices

// ==================== 可自定义配置 ====================
struct Config {
    /// 允许自动回车的 App 白名单（按应用名匹配，可随时增减）
    static let allowedAppNames: Set<String> = [
        "WeChat", "微信",
        "QQ",
        "Antigravity",
        "ChatGPT",
        "Grok Bot",
        "OpenCode",
        "Gemini"
    ]
    /// 豆包输入法的 Bundle Identifier
    static let doubaoBundleId = "com.bytedance.inputmethod.doubaoime"
    /// 豆包专属语音悬浮条的窗口层级（排除普通候选条 2147483629 与设置窗口 3）
    static let doubaoVoiceHudLayer: Int = 2147483628
    /// 鼠标前侧键编号（macOS 标准前侧键为 4：按住说话）
    static let mouseVoiceButtonNumber: Int64 = 4
    /// 鼠标后侧键编号（macOS 标准后侧键为 3：单击开录、再单击停止并发送）
    static let mouseBackButtonNumber: Int64 = 3
    /// 最短长按 Fn 时长（秒）：短于此值视为轻点切输入法，不触发
    static let minFnHoldSeconds: TimeInterval = 0.35
    /// 兜底等待时长（秒）：若某 App 输入框不支持读取文字，等豆包悬浮窗消失后再等这么久
    static let hudFallbackSettleSeconds: TimeInterval = 0.45
    /// 最大等待超时（秒）：网络慢时耐心等待，超时直接放弃，绝不乱按回车
    static let maxWaitSeconds: TimeInterval = 8.0
    /// 松手后的轮询检测间隔（秒）
    static let pollInterval: TimeInterval = 0.04
    /// 语音悬浮条状态巡检间隔（秒）：主引擎，即使豆包吞掉 Fn 也能 100% 感知
    static let hudWatchInterval: TimeInterval = 0.15
}

// ==================== 稳定等待档位 ====================
enum SettlePreset: Int, CaseIterable {
    case instant = 0
    case fast01 = 1
    case fast = 2
    case standard = 3

    var title: String {
        switch self {
        case .instant:  return "直发 (0秒)"
        case .fast01:   return "秒发 (0.1秒)"
        case .fast:     return "极速 (0.45秒)"
        case .standard: return "标准 (0.8秒)"
        }
    }

    var seconds: TimeInterval {
        switch self {
        case .instant:  return 0.0
        case .fast01:   return 0.10
        case .fast:     return 0.45
        case .standard: return 0.80
        }
    }
}

// ==================== 简单带时间戳日志 ====================
private let logFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateFormat = "HH:mm:ss.SSS"
    return f
}()

private func log(_ msg: String) {
    let ts = logFormatter.string(from: Date())
    print("[\(ts)] \(msg)")
    fflush(stdout)
}

// ==================== 核心状态机（语音悬浮条 + Fn 双引擎） ====================
final class DoubaoAutoSendController: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var statusMenuItem: NSMenuItem!
    private var launchAtLoginMenuItem: NSMenuItem!
    private var mouseVoiceMenuItem: NSMenuItem!
    private var toggleMenuItem: NSMenuItem!
    private var presetMenuItems: [SettlePreset: NSMenuItem] = [:]

    private let launchAgentLabel = "com.doubao.autosend"
    private var launchAgentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(launchAgentLabel).plist")
    }

    private var isEnabled = true
    private var mouseVoiceEnabled = true
    private var mouseVoiceHeld = false
    private var mouseToggleRecording = false
    private var currentPreset: SettlePreset = .fast01
    private var eventTap: CFMachPort?
    private var watchdogTimer: Timer?
    private var hudWatchTimer: Timer?

    // 语音状态（由 Fn 事件与语音悬浮条共同维护）
    private var fnPressed = false
    private var fnDownTime: Date?
    private var isVoiceHudRecording = false
    private var textBeforeVoice: String?
    private var hudWasSeen = false
    private var lastLoggedHudVisible: Bool?
    private var hasLoggedHudDetails = false

    // 松手 / 悬浮条消失后的上屏检测任务
    private var waitTimer: Timer?
    private var waitStartTime: Date?
    private var lastObservedText: String?
    private var lastTextChangeTime: Date?
    private var textDidChange = false
    private var hudDisappearedTime: Date?
    private var isSendingReturn = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        log("DoubaoAutoSend 启动（双引擎：语音悬浮条 + Fn），默认档位：\(currentPreset.title)")
        setupMenuBar()
        checkAccessibilityPermission()
        startEventTap()
        startHudWatchTimer()
        startWatchdog()
    }

    // MARK: - 顶部菜单栏 UI（macOS 原生 SF Symbols 矢量图标，自动适配深浅色模式）
    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        setMenuBarIconReady()

        let menu = NSMenu()
        statusMenuItem = NSMenuItem(title: "状态：就绪（自动监听语音）", action: nil, keyEquivalent: "")
        menu.addItem(statusMenuItem)
        menu.addItem(NSMenuItem.separator())

        let presetParent = NSMenuItem(title: "稳定等待档位", action: nil, keyEquivalent: "")
        let presetSubmenu = NSMenu()
        for preset in SettlePreset.allCases {
            let item = NSMenuItem(title: preset.title, action: #selector(selectPreset(_:)), keyEquivalent: "")
            item.target = self
            item.tag = preset.rawValue
            item.state = (preset == currentPreset) ? .on : .off
            presetSubmenu.addItem(item)
            presetMenuItems[preset] = item
        }
        presetParent.submenu = presetSubmenu
        menu.addItem(presetParent)

        launchAtLoginMenuItem = NSMenuItem(title: "开机自启", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchAtLoginMenuItem.target = self
        launchAtLoginMenuItem.state = isLaunchAtLoginEnabled() ? .on : .off
        menu.addItem(launchAtLoginMenuItem)

        mouseVoiceMenuItem = NSMenuItem(title: "鼠标侧键说话（前长按/后单击）", action: #selector(toggleMouseVoice), keyEquivalent: "")
        mouseVoiceMenuItem.target = self
        mouseVoiceMenuItem.state = mouseVoiceEnabled ? .on : .off
        menu.addItem(mouseVoiceMenuItem)

        menu.addItem(NSMenuItem.separator())

        toggleMenuItem = NSMenuItem(title: "暂停自动回车", action: #selector(toggleEnabled), keyEquivalent: "p")
        toggleMenuItem.target = self
        menu.addItem(toggleMenuItem)

        let quitItem = NSMenuItem(title: "退出", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func setMenuBarIcon(symbolName: String, fallback: String) {
        DispatchQueue.main.async { [weak self] in
            guard let button = self?.statusItem.button else { return }
            let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
            let base = NSImage(systemSymbolName: symbolName, accessibilityDescription: "DoubaoAutoSend")
                ?? NSImage(systemSymbolName: fallback, accessibilityDescription: "DoubaoAutoSend")
            if let image = base?.withSymbolConfiguration(config) {
                image.isTemplate = true
                button.image = image
                button.title = ""
            } else {
                button.image = nil
                button.title = "●"
            }
        }
    }

    private func setMenuBarIconReady() {
        setMenuBarIcon(symbolName: "waveform.and.mic", fallback: "mic.fill")
    }

    private func setMenuBarIconRecording() {
        setMenuBarIcon(symbolName: "waveform", fallback: "mic.circle.fill")
    }

    private func setMenuBarIconPaused() {
        setMenuBarIcon(symbolName: "mic.slash", fallback: "pause.circle")
    }

    // MARK: - 开机自启（LaunchAgent）
    private func isLaunchAtLoginEnabled() -> Bool {
        return FileManager.default.fileExists(atPath: launchAgentURL.path)
    }

    @objc private func toggleLaunchAtLogin() {
        let fm = FileManager.default
        if isLaunchAtLoginEnabled() {
            do {
                try fm.removeItem(at: launchAgentURL)
                launchAtLoginMenuItem.state = .off
                log("开机自启：已关闭")
                updateStatus("已关闭开机自启")
            } catch {
                log("关闭开机自启失败：\(error.localizedDescription)")
                updateStatus("关闭开机自启失败")
            }
        } else {
            let execPath = URL(fileURLWithPath: ProcessInfo.processInfo.arguments[0]).standardizedFileURL.path
            let plist: [String: Any] = [
                "Label": launchAgentLabel,
                "ProgramArguments": [execPath],
                "RunAtLoad": true,
                "KeepAlive": false,
                "StandardOutPath": "/tmp/doubao-autosend.log",
                "StandardErrorPath": "/tmp/doubao-autosend.log"
            ]
            do {
                let dir = launchAgentURL.deletingLastPathComponent()
                try fm.createDirectory(at: dir, withIntermediateDirectories: true)
                let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
                try data.write(to: launchAgentURL, options: .atomic)
                launchAtLoginMenuItem.state = .on
                log("开机自启：已开启（\(execPath)）")
                updateStatus("已开启开机自启")
            } catch {
                log("开启开机自启失败：\(error.localizedDescription)")
                updateStatus("开启开机自启失败")
            }
        }
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
    }

    private func updateStatus(_ text: String) {
        DispatchQueue.main.async { [weak self] in
            self?.statusMenuItem.title = "状态：\(text)"
        }
    }

    @objc private func selectPreset(_ sender: NSMenuItem) {
        guard let preset = SettlePreset(rawValue: sender.tag) else { return }
        currentPreset = preset
        for (key, item) in presetMenuItems {
            item.state = (key == preset) ? .on : .off
        }
        log("切换稳定等待档位为：\(preset.title)")
        updateStatus("已切换为\(preset.title)")
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
    }

    @objc private func toggleMouseVoice() {
        mouseVoiceEnabled.toggle()
        if !mouseVoiceEnabled {
            if mouseVoiceHeld {
                handleMouseVoiceButton(isDown: false)
            }
            if mouseToggleRecording {
                mouseToggleRecording = false
                sendSyntheticFn(isDown: false)
                if isEnabled { setMenuBarIconReady() }
            }
        }
        mouseVoiceMenuItem.state = mouseVoiceEnabled ? .on : .off
        log("鼠标侧键说话：\(mouseVoiceEnabled ? "开启" : "关闭")")
        updateStatus(mouseVoiceEnabled ? "已开启鼠标侧键说话" : "已关闭鼠标侧键说话")
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
    }

    @objc private func toggleEnabled() {
        isEnabled.toggle()
        isVoiceHudRecording = false
        cancelWaiting(reason: "已暂停")
        if isEnabled {
            setMenuBarIconReady()
        } else {
            setMenuBarIconPaused()
        }
        toggleMenuItem.title = isEnabled ? "暂停自动回车" : "开启自动回车"
        log("总开关：\(isEnabled ? "开启" : "暂停")")
        updateStatus(isEnabled ? "就绪（自动监听语音）" : "已暂停")
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
    }

    @objc private func quitApp() {
        log("用户退出")
        NSApp.terminate(nil)
    }

    // MARK: - 权限检查
    private func checkAccessibilityPermission() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(opts)
        log("AXIsProcessTrusted = \(trusted)")
        if !trusted {
            updateStatus("请在系统设置开启「辅助功能」权限")
        }
    }

    // MARK: - 主引擎：直接盯豆包专属语音悬浮条（不怕 Fn 被吃掉）
    private func startHudWatchTimer() {
        hudWatchTimer?.invalidate()
        hudWatchTimer = Timer.scheduledTimer(withTimeInterval: Config.hudWatchInterval, repeats: true) { [weak self] _ in
            guard let self, self.isEnabled else { return }
            let appName = self.frontmostAppName()
            guard Config.allowedAppNames.contains(appName) else {
                if self.isVoiceHudRecording {
                    self.isVoiceHudRecording = false
                }
                return
            }

            let hudNow = self.isDoubaoVoiceHudVisible()
            if hudNow && !self.isVoiceHudRecording {
                // 语音悬浮条刚出现 -> 开始录音
                self.isVoiceHudRecording = true
                self.hudWasSeen = true
                self.lastLoggedHudVisible = true
                if self.waitTimer != nil {
                    self.cancelWaiting(reason: nil)
                }
                // 如果 Fn 事件没有提前拍下文本快照，现在立刻补拍
                if !self.fnPressed || self.textBeforeVoice == nil {
                    self.textBeforeVoice = self.readFocusedInputText()
                    log("检测到豆包语音悬浮条出现（开始录音） | App：\(appName) | AX可读：\(self.textBeforeVoice != nil)")
                } else {
                    log("检测到豆包语音悬浮条出现（与 Fn 事件同步） | App：\(appName)")
                }
                self.updateStatus("录音中…")
                self.setMenuBarIconRecording()
            } else if !hudNow && self.isVoiceHudRecording {
                // 语音悬浮条刚消失 -> 录音/识别/纠错结束
                self.isVoiceHudRecording = false
                self.lastLoggedHudVisible = false
                log("豆包语音悬浮条已消失，进入上屏检测 | App：\(appName)")
                if self.waitTimer == nil && !self.fnPressed {
                    self.beginWaitingForEditComplete(hudAlreadyGone: true)
                }
            }
        }
    }

    // MARK: - 辅助引擎：全局事件监听（早拍快照 + 随时人工打断 + 鼠标前侧键桥接）
    private func startEventTap() {
        let mask = (1 << CGEventType.flagsChanged.rawValue)
                 | (1 << CGEventType.keyDown.rawValue)
                 | (1 << CGEventType.leftMouseDown.rawValue)
                 | (1 << CGEventType.otherMouseDown.rawValue)
                 | (1 << CGEventType.otherMouseUp.rawValue)

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let callback: CGEventTapCallBack = { _, type, event, userInfo in
            guard let userInfo else { return Unmanaged.passUnretained(event) }
            let ctrl = Unmanaged<DoubaoAutoSendController>.fromOpaque(userInfo).takeUnretainedValue()
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap = ctrl.eventTap {
                    CGEvent.tapEnable(tap: tap, enable: true)
                    DispatchQueue.main.async {
                        log("EventTap 被系统临时暂停，已自动恢复")
                    }
                }
                return Unmanaged.passUnretained(event)
            }
            // 鼠标侧键桥接（零耗时拦截，避免浏览器/应用前进跳页）
            if type == .otherMouseDown || type == .otherMouseUp {
                let btn = event.getIntegerValueField(.mouseEventButtonNumber)
                if type == .otherMouseDown {
                    DispatchQueue.main.async {
                        log("检测到鼠标按键：buttonNumber=\(btn)")
                    }
                }
                if ctrl.mouseVoiceEnabled && btn == Config.mouseVoiceButtonNumber {
                    let isDown = (type == .otherMouseDown)
                    DispatchQueue.main.async {
                        ctrl.handleMouseVoiceButton(isDown: isDown)
                    }
                    return nil
                }
                if ctrl.mouseVoiceEnabled && btn == Config.mouseBackButtonNumber {
                    if type == .otherMouseDown {
                        DispatchQueue.main.async {
                            ctrl.handleMouseBackToggle()
                        }
                    }
                    return nil
                }
                return Unmanaged.passUnretained(event)
            }
            // 回调内零耗时操作：只读取标志位后立即异步交给主线程，绝不触发系统超时
            let isFnDown = (type == .flagsChanged) ? event.flags.contains(.maskSecondaryFn) : false
            DispatchQueue.main.async {
                ctrl.handleEventOnMain(type: type, isFnNowDown: isFnDown)
            }
            return Unmanaged.passUnretained(event)
        }

        var usedTapName = "cghidEventTap"
        var createdTap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: callback,
            userInfo: selfPtr
        )
        if createdTap == nil {
            usedTapName = "cgSessionEventTap"
            createdTap = CGEvent.tapCreate(
                tap: .cgSessionEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: CGEventMask(mask),
                callback: callback,
                userInfo: selfPtr
            )
        }

        guard let tap = createdTap else {
            log("tapCreate failed（将仅使用豆包语音悬浮条主引擎）")
            return
        }

        eventTap = tap
        let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        log("tapCreate OK（层：\(usedTapName)），双引擎已就绪")
    }

    // 2 秒自愈看门狗：若系统因任何原因暂停了监听，自动无感恢复
    private func startWatchdog() {
        watchdogTimer?.invalidate()
        watchdogTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            if let tap = self.eventTap {
                if !CGEvent.tapIsEnabled(tap: tap) {
                    CGEvent.tapEnable(tap: tap, enable: true)
                    log("看门狗检测到 EventTap 被禁用，已自动恢复")
                }
            } else {
                self.startEventTap()
            }
        }
    }

    private func handleEventOnMain(type: CGEventType, isFnNowDown: Bool) {
        guard isEnabled else { return }

        // 1. 正在等待发送期间，只要用户碰了键盘或鼠标 -> 立刻取消自动回车
        if waitTimer != nil && !isSendingReturn {
            if type == .keyDown || type == .leftMouseDown {
                cancelWaiting(reason: "检测到手动操作（\(type == .keyDown ? "按键" : "鼠标点击")），已取消发送")
                return
            }
        }

        // 2. 监听 Fn 键按下与松开
        guard type == .flagsChanged else { return }
        handleFnStateChanged(isFnNowDown, source: "事件")
    }

    private func handleFnStateChanged(_ isFnNowDown: Bool, source: String) {
        if isFnNowDown && !fnPressed {
            fnPressed = true
            fnDownTime = Date()
            hudWasSeen = false
            lastLoggedHudVisible = nil
            cancelWaiting(reason: nil)

            let appName = frontmostAppName()
            let allowed = Config.allowedAppNames.contains(appName)
            log("Fn 按下 [\(source)] | 前台 App：\(appName) | 白名单：\(allowed)")
            if allowed {
                textBeforeVoice = readFocusedInputText()
                if let t = textBeforeVoice {
                    log("AXValue 按下前可读，长度=\(t.count)")
                } else {
                    log("AXValue 按下前不可读 (nil)")
                }
                updateStatus("录音中（未松手，不会发送）…")
                setMenuBarIconRecording()
            }
        } else if !isFnNowDown && fnPressed {
            fnPressed = false
            let holdDuration = Date().timeIntervalSince(fnDownTime ?? Date())
            let appName = frontmostAppName()
            log(String(format: "Fn 松开 [%@] | 按住时长=%.2fs | 前台 App：%@", source, holdDuration, appName))

            guard holdDuration >= Config.minFnHoldSeconds else {
                log("忽略：短按 Fn")
                updateStatus("短按忽略")
                return
            }
            guard Config.allowedAppNames.contains(appName) else {
                log("忽略：App 不在白名单（\(appName)）")
                return
            }
            beginWaitingForEditComplete(hudAlreadyGone: false)
        }
    }

    // MARK: - 检测“消息是否编辑完成”
    private func beginWaitingForEditComplete(hudAlreadyGone: Bool) {
        let now = Date()
        waitStartTime = now
        lastObservedText = textBeforeVoice
        lastTextChangeTime = nil
        textDidChange = false
        hudDisappearedTime = hudAlreadyGone ? now : nil

        if !hudAlreadyGone {
            let hudNow = isDoubaoVoiceHudVisible()
            lastLoggedHudVisible = hudNow
            if hudNow {
                hudWasSeen = true
                log("松手瞬间检测到豆包语音悬浮条：可见")
            } else {
                log("松手瞬间检测到豆包语音悬浮条：不可见")
            }
        }
        updateStatus("等待豆包文字上屏…")

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.waitTimer?.invalidate()
            self.waitTimer = Timer.scheduledTimer(withTimeInterval: Config.pollInterval, repeats: true) { [weak self] _ in
                self?.pollEditStatus()
            }
            // 立刻执行一次检查，减少 0 秒直发 / 0.1 秒秒发的额外等待
            self.pollEditStatus()
        }
    }

    // MARK: - 鼠标侧键桥接 -> 模拟 Fn 唤起豆包语音
    private func handleMouseVoiceButton(isDown: Bool) {
        if isDown && !mouseVoiceHeld {
            if mouseToggleRecording {
                mouseToggleRecording = false
            }
            mouseVoiceHeld = true
            cancelWaiting(reason: nil)
            let appName = frontmostAppName()
            log("鼠标前侧键按下 -> 模拟 Fn 按下 | 前台 App：\(appName)")
            if isEnabled && Config.allowedAppNames.contains(appName) {
                textBeforeVoice = readFocusedInputText()
                updateStatus("录音中（鼠标前侧键按住）…")
                setMenuBarIconRecording()
            }
            sendSyntheticFn(isDown: true)
        } else if !isDown && mouseVoiceHeld {
            mouseVoiceHeld = false
            log("鼠标前侧键松开 -> 模拟 Fn 松开")
            sendSyntheticFn(isDown: false)
        }
    }

    private func handleMouseBackToggle() {
        if !mouseToggleRecording {
            mouseToggleRecording = true
            cancelWaiting(reason: nil)
            let appName = frontmostAppName()
            log("鼠标后侧键单击 -> 开始录音（模拟 Fn 按下） | 前台 App：\(appName)")
            if isEnabled && Config.allowedAppNames.contains(appName) {
                textBeforeVoice = readFocusedInputText()
                updateStatus("录音中（后侧键已锁定，再按一次发送）…")
                setMenuBarIconRecording()
            }
            sendSyntheticFn(isDown: true)
        } else {
            mouseToggleRecording = false
            log("鼠标后侧键再次单击 -> 停止录音并等待发送（模拟 Fn 松开）")
            sendSyntheticFn(isDown: false)
        }
    }

    private func sendSyntheticFn(isDown: Bool) {
        let src = CGEventSource(stateID: .hidSystemState)
        guard let ev = CGEvent(keyboardEventSource: src, virtualKey: 63, keyDown: isDown) else { return }
        ev.type = .flagsChanged
        ev.flags = isDown ? .maskSecondaryFn : []
        ev.post(tap: .cghidEventTap)
    }

    private func pollEditStatus() {
        // 安全门禁 1：若 Fn 或鼠标侧键仍处于录音状态，绝不发送
        if fnPressed || mouseVoiceHeld || mouseToggleRecording {
            cancelWaiting(reason: "检测到仍在录音，已取消发送")
            return
        }

        let now = Date()
        let start = waitStartTime ?? now
        if now.timeIntervalSince(start) > Config.maxWaitSeconds {
            cancelWaiting(reason: "等待超时（8秒），未发送")
            return
        }

        // 安全门禁 2：只要豆包语音悬浮条还在显示，就绝不提前按回车
        let hudVisible = isDoubaoVoiceHudVisible()
        if hudVisible != lastLoggedHudVisible {
            lastLoggedHudVisible = hudVisible
            log("豆包语音悬浮条状态变化：\(hudVisible ? "可见" : "已消失")")
        }
        if hudVisible {
            hudWasSeen = true
            hudDisappearedTime = nil
            return
        } else if hudWasSeen && hudDisappearedTime == nil {
            hudDisappearedTime = now
        }

        // 优先策略：通过输入框真实文字变化判断
        if let currentText = readFocusedInputText() {
            let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
            if currentText != lastObservedText {
                log("AXValue 变化：旧长度=\(lastObservedText?.count ?? -1) -> 新长度=\(currentText.count)")
                lastObservedText = currentText
                lastTextChangeTime = now
                if currentText != textBeforeVoice && !trimmed.isEmpty {
                    textDidChange = true
                    if currentPreset.seconds <= 0 {
                        fireReturnAndReset(reason: "上屏0秒直发")
                        return
                    }
                    updateStatus("文字上屏，等待稳定（\(currentPreset.title)）…")
                }
                return
            }
            if textDidChange, let changeTime = lastTextChangeTime,
               now.timeIntervalSince(changeTime) >= currentPreset.seconds {
                fireReturnAndReset(reason: "AXValue 稳定（\(currentPreset.title)）")
            }
            return
        }

        // 兜底策略：某些特殊窗口（如 Electron 富文本）不支持读取 AXValue
        if let hudGone = hudDisappearedTime {
            let waitNeeded = (currentPreset == .instant) ? 0.08 : currentPreset.seconds
            if now.timeIntervalSince(hudGone) >= waitNeeded {
                fireReturnAndReset(reason: String(format: "悬浮条消失兜底（等待%.2fs）", waitNeeded))
            }
        } else if !hudWasSeen {
            let waitNeeded = (currentPreset == .instant) ? 0.08 : max(Config.hudFallbackSettleSeconds, currentPreset.seconds)
            if now.timeIntervalSince(start) >= waitNeeded {
                fireReturnAndReset(reason: String(format: "AXValue不可读+悬浮条已消失兜底（等待%.2fs）", waitNeeded))
            }
        }
    }

    private func fireReturnAndReset(reason: String) {
        if fnPressed || mouseVoiceHeld || mouseToggleRecording {
            cancelWaiting(reason: "发送前复查到仍在录音，已中止")
            return
        }
        if isDoubaoVoiceHudVisible() {
            return
        }

        waitTimer?.invalidate()
        waitTimer = nil
        textBeforeVoice = nil
        isSendingReturn = true
        log("触发自动回车！原因：\(reason)")
        sendReturnKey()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            self?.isSendingReturn = false
        }
        updateStatus("已自动发送 ✅")
        if isEnabled { setMenuBarIconReady() }
    }

    private func cancelWaiting(reason: String?) {
        waitTimer?.invalidate()
        waitTimer = nil
        if let reason {
            log("取消等待：\(reason)")
            updateStatus(reason)
            if isEnabled { setMenuBarIconReady() }
        }
    }

    // MARK: - 系统辅助工具函数
    private func frontmostAppName() -> String {
        return NSWorkspace.shared.frontmostApplication?.localizedName ?? ""
    }

    private func readFocusedInputText() -> String? {
        let systemWide = AXUIElementCreateSystemWide()
        var focusedObj: CFTypeRef?
        guard AXUIElementCopyAttributeValue(systemWide, kAXFocusedUIElementAttribute as CFString, &focusedObj) == .success,
              let focusedElement = focusedObj else { return nil }
        var valueObj: CFTypeRef?
        guard AXUIElementCopyAttributeValue(focusedElement as! AXUIElement, kAXValueAttribute as CFString, &valueObj) == .success else {
            return nil
        }
        return valueObj as? String
    }

    private func doubaoPIDs() -> Set<Int32> {
        var pids = Set<Int32>()
        for app in NSWorkspace.shared.runningApplications {
            if app.bundleIdentifier == Config.doubaoBundleId {
                pids.insert(app.processIdentifier)
            }
        }
        return pids
    }

    /// 精确检测豆包专属语音悬浮条（layer == 2147483628），排除普通拼音候选条与设置窗口
    private func isDoubaoVoiceHudVisible() -> Bool {
        let targetPIDs = doubaoPIDs()
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        for win in list {
            let pid = (win[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? -1
            let owner = win[kCGWindowOwnerName as String] as? String ?? ""
            let isDoubao = targetPIDs.contains(pid)
                || owner.contains("豆包输入法")
                || owner.localizedCaseInsensitiveContains("DoubaoIme")
            guard isDoubao else { continue }

            let layer = (win[kCGWindowLayer as String] as? NSNumber)?.intValue ?? -1
            guard layer == Config.doubaoVoiceHudLayer else { continue }

            let alpha = win[kCGWindowAlpha as String] as? Double ?? 0
            let bounds = win[kCGWindowBounds as String] as? [String: Any]
            let w = bounds?["Width"] as? Double ?? 0
            let h = bounds?["Height"] as? Double ?? 0
            if alpha > 0.05 && w > 40 && h > 20 {
                if !hasLoggedHudDetails {
                    hasLoggedHudDetails = true
                    log("首次命中豆包专属语音悬浮条：owner=\(owner), layer=\(layer), bounds=\(bounds ?? [:])")
                }
                return true
            }
        }
        return false
    }

    private func sendReturnKey() {
        let src = CGEventSource(stateID: .hidSystemState)
        let down = CGEvent(keyboardEventSource: src, virtualKey: 36, keyDown: true)
        let up = CGEvent(keyboardEventSource: src, virtualKey: 36, keyDown: false)
        down?.post(tap: .cgSessionEventTap)
        up?.post(tap: .cgSessionEventTap)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory) // 纯菜单栏图标，不占 Dock 栏
let controller = DoubaoAutoSendController()
app.delegate = controller
app.run()
