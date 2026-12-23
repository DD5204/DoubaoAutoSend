#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
; DoubaoAutoSend for Windows (AutoHotkey v2)
; 豆包输入法 Windows 版语音结束自动回车发送脚本
;
; 使用方法：
;   1. 安装 AutoHotkey v2：https://www.autohotkey.com/
;   2. 双击运行本脚本，系统托盘会出现图标
;   3. 在白名单聊天/AI 软件中长按右 Alt（豆包默认语音键）说话并松开
;   4. 松开后等待设定延迟，自动发送回车（{Enter}）
;   5. 等待期间按任意键或点击鼠标左键即可取消发送
; ============================================================

; -------------------- 可自定义配置 --------------------
global AllowedExes := Map(
    "WeChat.exe", true,
    "Weixin.exe", true,
    "QQ.exe", true,
    "Antigravity.exe", true,
    "ChatGPT.exe", true,
    "msedge.exe", true,
    "chrome.exe", true,
    "DingTalk.exe", true,
    "Feishu.exe", true,
    "OpenCode.exe", true,
    "Gemini.exe", true
)

; 最短长按时长（毫秒）：短于此值视为轻点，不触发自动回车
global MinHoldMs := 350

; 豆包语音悬浮窗候选进程名（若安装版本不同，可按实际进程名增补）
global DoubaoExeNames := ["DoubaoIme.exe", "Doubao.exe", "doubao_ime.exe"]

; 最大等待豆包悬浮窗消失超时（毫秒）
global MaxHudWaitMs := 8000

; -------------------- 运行状态 --------------------
global IsEnabled := true
global MouseVoiceEnabled := true
global MouseVoiceHeld := false
global MouseToggleRecording := false
global SettleMs := 100          ; 默认：秒发 (0.1秒)
global VoiceKeyDownTick := 0
global PendingSend := false
global WaitStartTick := 0
global SendTimerFn := PollAndSend

; -------------------- 系统托盘菜单 --------------------
A_IconTip := "DoubaoAutoSend（豆包语音自动发送）"
SetupTrayMenu()

SetupTrayMenu() {
    global IsEnabled, SettleMs
    tray := A_TrayMenu
    tray.Delete()
    tray.Add("DoubaoAutoSend - 就绪", (*) => 0)
    tray.Disable("DoubaoAutoSend - 就绪")
    tray.Add()

    presetMenu := Menu()
    presetMenu.Add("直发 (0秒)", (*) => SetPreset(0, "直发 (0秒)"))
    presetMenu.Add("秒发 (0.1秒)", (*) => SetPreset(100, "秒发 (0.1秒)"))
    presetMenu.Add("极速 (0.45秒)", (*) => SetPreset(450, "极速 (0.45秒)"))
    presetMenu.Add("标准 (0.8秒)", (*) => SetPreset(800, "标准 (0.8秒)"))
    presetMenu.Add("稳妥 (1.2秒)", (*) => SetPreset(1200, "稳妥 (1.2秒)"))
    presetMenu.Check("秒发 (0.1秒)")
    tray.Add("稳定等待档位", presetMenu)
    tray.Add()

    tray.Add("鼠标侧键说话（前长按/后单击）", ToggleMouseVoice)
    tray.Check("鼠标侧键说话（前长按/后单击）")
    tray.Add("暂停自动回车", ToggleEnabled)
    tray.Add("退出", (*) => ExitApp())
    global PresetSubmenu := presetMenu
}

SetPreset(ms, label) {
    global SettleMs, PresetSubmenu
    SettleMs := ms
    for _, name in ["直发 (0秒)", "秒发 (0.1秒)", "极速 (0.45秒)", "标准 (0.8秒)", "稳妥 (1.2秒)"] {
        PresetSubmenu.Uncheck(name)
    }
    PresetSubmenu.Check(label)
    TrayTip("DoubaoAutoSend", "已切换为：" label, 1)
}

ToggleMouseVoice(*) {
    global MouseVoiceEnabled, MouseVoiceHeld, MouseToggleRecording
    MouseVoiceEnabled := !MouseVoiceEnabled
    if !MouseVoiceEnabled {
        if MouseVoiceHeld || MouseToggleRecording {
            MouseVoiceHeld := false
            MouseToggleRecording := false
            SendInput("{RAlt up}")
        }
    }
    if MouseVoiceEnabled {
        A_TrayMenu.Check("鼠标侧键说话（前长按/后单击）")
        TrayTip("DoubaoAutoSend", "已开启鼠标侧键说话", 1)
    } else {
        A_TrayMenu.Uncheck("鼠标侧键说话（前长按/后单击）")
        TrayTip("DoubaoAutoSend", "已关闭鼠标侧键说话", 1)
    }
}

ToggleEnabled(*) {
    global IsEnabled
    IsEnabled := !IsEnabled
    CancelPending()
    if IsEnabled {
        A_TrayMenu.Uncheck("暂停自动回车")
        TrayTip("DoubaoAutoSend", "已开启自动回车", 1)
    } else {
        A_TrayMenu.Check("暂停自动回车")
        TrayTip("DoubaoAutoSend", "已暂停自动回车", 1)
    }
}

; -------------------- 监听鼠标前侧键（XButton2）按住唤起豆包语音 --------------------
#HotIf MouseVoiceEnabled
*XButton2:: {
    global IsEnabled, MouseVoiceHeld, VoiceKeyDownTick
    if !MouseVoiceHeld {
        MouseVoiceHeld := true
        CancelPending()
        if IsEnabled
            VoiceKeyDownTick := A_TickCount
        SendInput("{RAlt down}")
    }
}

*XButton2 up:: {
    global IsEnabled, MouseVoiceHeld, VoiceKeyDownTick, MinHoldMs, PendingSend, WaitStartTick, SendTimerFn
    if !MouseVoiceHeld
        return
    MouseVoiceHeld := false
    SendInput("{RAlt up}")

    if !IsEnabled || VoiceKeyDownTick = 0 {
        VoiceKeyDownTick := 0
        return
    }
    heldMs := A_TickCount - VoiceKeyDownTick
    VoiceKeyDownTick := 0

    if heldMs < MinHoldMs
        return
    if !IsFrontAppAllowed()
        return

    PendingSend := true
    WaitStartTick := A_TickCount
    SetTimer(SendTimerFn, 50)
}
; -------------------- 监听鼠标后侧键（XButton1）单击开关录音 --------------------
*XButton1:: {
    global IsEnabled, MouseToggleRecording, VoiceKeyDownTick, PendingSend, WaitStartTick, SendTimerFn
    if !MouseToggleRecording {
        MouseToggleRecording := true
        CancelPending()
        VoiceKeyDownTick := A_TickCount
        SendInput("{RAlt down}")
    } else {
        MouseToggleRecording := false
        VoiceKeyDownTick := 0
        SendInput("{RAlt up}")
        if IsEnabled && IsFrontAppAllowed() {
            PendingSend := true
            WaitStartTick := A_TickCount
            SetTimer(SendTimerFn, 50)
        }
    }
}

*XButton1 up:: return
#HotIf

; -------------------- 监听豆包默认语音键：右 Alt --------------------
; ~ 前缀确保不拦截原始按键，完全不影响豆包输入法本身录音
~*RAlt:: {
    global IsEnabled, VoiceKeyDownTick
    if !IsEnabled
        return
    if VoiceKeyDownTick = 0 {
        VoiceKeyDownTick := A_TickCount
        CancelPending()
    }
}

~*RAlt up:: {
    global IsEnabled, VoiceKeyDownTick, MinHoldMs, PendingSend, WaitStartTick, SendTimerFn
    if !IsEnabled || VoiceKeyDownTick = 0 {
        VoiceKeyDownTick := 0
        return
    }
    heldMs := A_TickCount - VoiceKeyDownTick
    VoiceKeyDownTick := 0

    if heldMs < MinHoldMs
        return
    if !IsFrontAppAllowed()
        return

    PendingSend := true
    WaitStartTick := A_TickCount
    SetTimer(SendTimerFn, 50)
}

; 等待期间鼠标左键点击 -> 取消自动发送
~*LButton:: {
    if PendingSend
        CancelPending()
}

; 等待期间按任意常见键（Esc/退格/空格等）-> 取消自动发送
~*Esc::CancelIfPending()
~*BackSpace::CancelIfPending()
~*Space::CancelIfPending()
~*Enter::CancelIfPending()

CancelIfPending() {
    global PendingSend
    if PendingSend
        CancelPending()
}

CancelPending() {
    global PendingSend, SendTimerFn
    PendingSend := false
    SetTimer(SendTimerFn, 0)
}

PollAndSend() {
    global PendingSend, WaitStartTick, SettleMs, MaxHudWaitMs, VoiceKeyDownTick

    if !PendingSend {
        CancelPending()
        return
    }
    ; 若右 Alt 或鼠标侧键仍在录音状态，中止发送
    if GetKeyState("RAlt", "P") || MouseVoiceHeld || MouseToggleRecording || VoiceKeyDownTick != 0 {
        CancelPending()
        return
    }
    ; 超过最大等待时间则放弃
    elapsed := A_TickCount - WaitStartTick
    if elapsed > MaxHudWaitMs {
        CancelPending()
        return
    }
    ; 若检测到豆包语音悬浮窗仍显示在屏幕，继续等待
    if IsDoubaoHudVisible()
        return

    if elapsed >= SettleMs {
        CancelPending()
        if !GetKeyState("RAlt", "P") && IsFrontAppAllowed() {
            SendInput("{Enter}")
        }
    }
}

IsFrontAppAllowed() {
    global AllowedExes
    try {
        exe := WinGetProcessName("A")
        return AllowedExes.Has(exe)
    } catch {
        return false
    }
}

IsDoubaoHudVisible() {
    global DoubaoExeNames
    for _, exeName in DoubaoExeNames {
        try {
            hwnds := WinGetList("ahk_exe " exeName)
            for hwnd in hwnds {
                ; 只把小尺寸悬浮条视为语音识别窗，排除大型设置主窗口
                WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
                if (w > 40 && w < 650 && h > 20 && h < 180)
                    return true
            }
        }
    }
    return false
}
