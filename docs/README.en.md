<p align="center">
  <a href="../README.md">简体中文</a> ·
  <strong>English</strong> ·
  <a href="./README.zh-TW.md">繁體中文</a> ·
  <a href="./README.ja.md">日本語</a> ·
  <a href="./README.ko.md">한국어</a> ·
  <a href="./README.es.md">Español</a> ·
  <a href="./README.fr.md">Français</a> ·
  <a href="./README.de.md">Deutsch</a>
</p>

<p align="center">
  <img src="../assets/banner.png" alt="DoubaoAutoSend" width="100%" />
</p>

# DoubaoAutoSend

![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-blue)
![License](https://img.shields.io/badge/license-MIT-green)
![Dependencies](https://img.shields.io/badge/dependencies-zero-brightgreen)

A lightweight, open-source utility that adds **"auto-send with Enter after voice dictation"** to **Doubao Input Method** on macOS and Windows.

---

## Key Features

- **Dual-Engine Detection (macOS)**: Primarily monitors Doubao's dedicated voice HUD window (`layer = 2147483628`), paired with a `cghidEventTap` listener for early input snapshots and instant manual cancellation—stays reliable even if Doubao swallows `Fn` events at a lower layer.
- **Dual Mouse Side Buttons**:
  - **Forward button** (macOS `Button 4` / Windows `XButton2`): hold to dictate, release to auto-send;
  - **Back button** (macOS `Button 3` / Windows `XButton1`): click to start recording, click again to stop and auto-send (hands-free for long dictation);
  - Automatically suppresses browser Forward/Back navigation and includes a dedicated menu bar / tray toggle.
- **Non-Intrusive**: Never hijacks your microphone or intercepts speech recognition; Doubao's built-in smart correction and punctuation remain fully intact.
- **Native Menu Bar Icon (macOS)**: Uses crisp SF Symbols (`waveform.and.mic` / `waveform` / `mic.slash`) that automatically adapt to Light/Dark Mode and reflect Ready, Recording, and Paused states.
- **Configurable Send Delay**: macOS offers `0s (Instant)` / `0.1s (Default)` / `0.45s (Fast)` / `0.8s (Standard)`; Windows also includes `1.2s (Safe)`.
- **Safety Guards Against Accidental Sends**:
  - Never sends while the voice key is still held down; pressing it again cancels any pending send.
  - Active only inside your allowlisted chat / AI apps—never triggers in editors or terminals.
  - Press any key (e.g., `Esc`, `Backspace`) or click the left mouse button to cancel immediately.
  - Short taps (`< 0.35s`) are ignored.
- **One-Click Launch at Login (macOS)**: Toggle directly from the menu bar via `LaunchAgent`.
- **Ultra-Lightweight**: Single-file native Swift source, compiled binary is ~`128 KB`, with near `0.0%` idle CPU usage.

---

## Project Structure

```text
DoubaoAutoSend/
├── macos/
│   ├── DoubaoAutoSend.swift   # Native macOS Swift source (zero dependencies)
│   └── build.sh               # One-step build script
├── windows/
│   └── DoubaoAutoSend.ahk     # Windows AutoHotkey v2 script
├── docs/                      # Localized READMEs
├── LICENSE                    # MIT License
└── README.md                  # Simplified Chinese README
```

---

## Quick Start (macOS)

> Works with Doubao Input Method on macOS using hold-to-talk on the **`Fn`** key.

1. **Build**
   ```bash
   chmod +x macos/build.sh
   ./macos/build.sh
   ```
2. **Run**
   ```bash
   nohup ./DoubaoAutoSend >/tmp/doubao-autosend.log 2>&1 &
   ```
3. **Grant Permission**  
   On first launch, go to **System Settings → Privacy & Security → Accessibility** and enable `DoubaoAutoSend`.
4. **Menu Bar Controls**  
   Click the native waveform-mic icon in the top-right menu bar to view status, switch delay presets, toggle **Launch at Login**, pause, or quit.

---

## Quick Start (Windows)

> Works with Doubao Input Method on Windows using the default **`Right Alt` (`RAlt`)** voice key.

1. Install [AutoHotkey v2](https://www.autohotkey.com/).
2. Double-click `windows/DoubaoAutoSend.ahk`.
3. Right-click the system tray icon to switch delay presets, pause, or exit.

---

## Customizing the Allowlist

- **macOS**: Edit `Config.allowedAppNames` in `macos/DoubaoAutoSend.swift`, then re-run `./macos/build.sh`.
- **Windows**: Edit `AllowedExes` in `windows/DoubaoAutoSend.ahk`, save, and reload the script.

Default allowlist includes: WeChat (`WeChat` / `微信`), `QQ`, `Antigravity`, `ChatGPT`, `Grok Bot`, `OpenCode`, and `Gemini` (Windows also includes `msedge.exe`, `chrome.exe`, `DingTalk.exe`, and `Feishu.exe`).

---

## FAQ

**1. Why does it only work in allowlisted apps?**  
To prevent accidental Enter presses while coding, typing terminal commands, or writing documents.

**2. How do I cancel a send if I spot a typo?**  
While waiting to send, press any key (such as `Esc` or `Backspace`) or click the left mouse button to cancel immediately.

**3. Is my data safe?**  
100% local execution with zero network requests. Accessibility permission is used strictly to detect when dictation finishes and to send the Enter key.

---

## License

[MIT](../LICENSE)
