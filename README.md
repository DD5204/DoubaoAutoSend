<p align="center">
  <strong>简体中文</strong> ·
  <a href="docs/README.en.md">English</a> ·
  <a href="docs/README.zh-TW.md">繁體中文</a> ·
  <a href="docs/README.ja.md">日本語</a> ·
  <a href="docs/README.ko.md">한국어</a> ·
  <a href="docs/README.es.md">Español</a> ·
  <a href="docs/README.fr.md">Français</a> ·
  <a href="docs/README.de.md">Deutsch</a>
</p>

<p align="center">
  <img src="assets/banner.png" alt="DoubaoAutoSend" width="100%" />
</p>

# DoubaoAutoSend

![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-blue)
![License](https://img.shields.io/badge/license-MIT-green)
![Dependencies](https://img.shields.io/badge/dependencies-zero-brightgreen)

为 **豆包输入法**（macOS / Windows）补上「语音说完 → 自动回车发送」的轻量级开源效率工具。

---

## 核心特性

- **双引擎防吞键（macOS）**：主引擎直接监听豆包专属语音悬浮条（`layer = 2147483628`），辅以 `cghidEventTap` 早拍输入框快照与按键打断，即使豆包在底层吃掉 `Fn` 事件也能稳定触发。
- **鼠标双侧键说话**：
  - **前侧键**（macOS `Button 4` / Windows `XButton2`）：按住说话、松手自动发送；
  - **后侧键**（macOS `Button 3` / Windows `XButton1`）：单击开录、再单击停止并自动发送（说长句不累手）；
  - 自动拦截网页“前进 / 后退”跳页，菜单栏 / 托盘内置独立开关可随时关闭。
- **零侵入、不抢麦克风**：只旁观、不拦截豆包语音识别，完整保留豆包自带的智能纠错与标点补全。
- **原生菜单栏图标（macOS）**：使用 SF Symbols 矢量图标（`waveform.and.mic` / `waveform` / `mic.slash`），自动适配深浅色模式并随待机 / 录音 / 暂停状态切换。
- **多档延迟可调**：macOS 支持 `直发 (0秒)` / `秒发 (0.1秒，默认)` / `极速 (0.45秒)` / `标准 (0.8秒)`；Windows 额外支持 `稳妥 (1.2秒)`。
- **完备防误发保护**：
  - 未松开语音键绝不发送；重新按下会立刻取消待发任务。
  - 仅在白名单聊天 / AI 软件中生效，文档和终端里绝不乱按回车。
  - 等待发送期间按任意键（如 `Esc`、退格）或点击鼠标左键，立即取消发送。
  - 短按语音键（`< 0.35s`）自动忽略，防止误触。
- **一键开机自启（macOS）**：菜单栏内置「开机自启」勾选开关，基于 `LaunchAgent` 实现。
- **极致轻量**：单文件原生 Swift 源码，编译产物仅约 `128 KB`，平时待机 CPU 占用接近 `0.0%`。

---

## 目录结构

```text
DoubaoAutoSend/
├── macos/
│   ├── DoubaoAutoSend.swift   # macOS 原生 Swift 源码（零第三方依赖）
│   └── build.sh               # 一键编译脚本
├── windows/
│   └── DoubaoAutoSend.ahk     # Windows AutoHotkey v2 脚本
├── docs/                      # 多语言说明文档
├── LICENSE                    # MIT 开源协议
└── README.md                  # 简体中文文档
```

---

## macOS 快速开始

> 适配豆包输入法 macOS 版长按左下角 **`Fn`** 说话。

1. **编译**
   ```bash
   chmod +x macos/build.sh
   ./macos/build.sh
   ```
2. **运行**
   ```bash
   nohup ./DoubaoAutoSend >/tmp/doubao-autosend.log 2>&1 &
   ```
3. **开启权限**  
   首次运行请前往 **系统设置 → 隐私与安全性 → 辅助功能**，勾选 `DoubaoAutoSend`。
4. **菜单栏控制**  
   屏幕右上角会出现原生声波麦克风图标，点击可查看实时状态、切换四档稳定等待时间、一键开启/关闭「开机自启」、暂停或退出。

---

## Windows 快速开始

> 适配豆包输入法 Windows 版默认语音键 **`右 Alt`（`RAlt`）**。

1. 安装 [AutoHotkey v2](https://www.autohotkey.com/)。
2. 双击运行 `windows/DoubaoAutoSend.ahk`。
3. 右键系统托盘图标可切换延迟档位、暂停或退出。

---

## 自定义白名单

- **macOS**：编辑 `macos/DoubaoAutoSend.swift` 中的 `Config.allowedAppNames`，然后重新运行 `./macos/build.sh`。
- **Windows**：编辑 `windows/DoubaoAutoSend.ahk` 中的 `AllowedExes`，保存后重新运行脚本。

默认已包含：微信（`WeChat` / `微信`）、`QQ`、`Antigravity`、`ChatGPT`、`Grok Bot`、`OpenCode`、`Gemini`（Windows 版额外包含 `msedge.exe`、`chrome.exe`、`DingTalk.exe`、`Feishu.exe`）。

---

## 常见问题

**1. 为什么只在白名单软件里生效？**  
为了防止你在写代码、敲终端命令或编辑文档时因为语音误触而意外提交或换行。

**2. 识别完发现有错字，怎么临时取消自动发送？**  
在等待发送期间，按一下任意键（例如 `Esc`、退格）或点击一下鼠标左键，自动发送会立刻取消。

**3. 隐私与安全吗？**  
完全本地运行、零网络请求、不收集或上传任何输入内容与账号信息。辅助功能权限仅用于检测语音输入结束状态与补敲回车键。

---

## License

[MIT](./LICENSE)
