<p align="center">
  <a href="../README.md">简体中文</a> ·
  <a href="./README.en.md">English</a> ·
  <strong>繁體中文</strong> ·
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

為 **豆包輸入法**（macOS / Windows）補上「語音說完 → 自動 Enter 傳送」的輕量級開源效率工具。

---

## 核心特色

- **雙引擎防吃鍵（macOS）**：主引擎直接偵測豆包專屬語音懸浮條（`layer = 2147483628`），搭配 `cghidEventTap` 提前記錄輸入框快照與按鍵中斷，即使豆包在底層攔截 `Fn` 事件也能穩定觸發。
- **滑鼠雙側鍵說話**：
  - **前側鍵**（macOS `Button 4` / Windows `XButton2`）：按住說話、放開自動傳送；
  - **後側鍵**（macOS `Button 3` / Windows `XButton1`）：單擊開始錄音、再單擊停止並自動傳送（長句不累手）；
  - 自動攔截網頁「前進 / 後退」跳頁，選單列 / 系統匣內建獨立開關。
- **零侵入、不搶麥克風**：僅旁觀不攔截語音辨識，完整保留豆包內建的智慧糾錯與標點補全。
- **原生選單列圖示（macOS）**：採用 SF Symbols 向量圖示（`waveform.and.mic` / `waveform` / `mic.slash`），自動適應淺色/深色模式並隨待機、錄音與暫停狀態切換。
- **多檔延遲可調**：macOS 提供 `直發 (0秒)` / `秒發 (0.1秒，預設)` / `極速 (0.45秒)` / `標準 (0.8秒)`；Windows 額外提供 `穩妥 (1.2秒)`。
- **完整防誤傳保護**：
  - 未放開語音鍵絕不傳送；重新按下會立即取消待傳任務。
  - 僅在白名單聊天 / AI 軟體中生效，文件與終端機內絕不亂按 Enter。
  - 等待期間按任意鍵（如 `Esc`、退格）或點擊滑鼠左鍵即可取消。
  - 短按語音鍵（`< 0.35s`）自動忽略，避免誤觸。
- **一鍵開機自啟（macOS）**：選單列內建「開機自啟」勾選開關，基於 `LaunchAgent` 實作。
- **極致輕量**：單檔原生 Swift 原始碼，編譯後僅約 `128 KB`，平時待機 CPU 佔用接近 `0.0%`。

---

## 目錄結構

```text
DoubaoAutoSend/
├── macos/
│   ├── DoubaoAutoSend.swift   # macOS 原生 Swift 原始碼（零第三方依賴）
│   └── build.sh               # 一鍵編譯腳本
├── windows/
│   └── DoubaoAutoSend.ahk     # Windows AutoHotkey v2 腳本
├── docs/                      # 多語言說明文件
├── LICENSE                    # MIT 開源授權
└── README.md                  # 簡體中文文件
```

---

## macOS 快速開始

> 適配豆包輸入法 macOS 版長按左下角 **`Fn`** 說話。

1. **編譯**
   ```bash
   chmod +x macos/build.sh
   ./macos/build.sh
   ```
2. **執行**
   ```bash
   nohup ./DoubaoAutoSend >/tmp/doubao-autosend.log 2>&1 &
   ```
3. **開啟權限**  
   首次執行請前往 **系統設定 → 隱私權與安全性 → 輔助使用**，勾選 `DoubaoAutoSend`。
4. **選單列控制**  
   點擊右上角原生聲波麥克風圖示，即可檢視狀態、切換延遲檔位、開關「開機自啟」、暫停或結束。

---

## Windows 快速開始

> 適配豆包輸入法 Windows 版預設語音鍵 **`右 Alt`（`RAlt`）**。

1. 安裝 [AutoHotkey v2](https://www.autohotkey.com/)。
2. 雙擊執行 `windows/DoubaoAutoSend.ahk`。
3. 右鍵系統匣圖示可切換延遲檔位、暫停或結束。

---

## 自訂白名單

- **macOS**：編輯 `macos/DoubaoAutoSend.swift` 中的 `Config.allowedAppNames`，重新執行 `./macos/build.sh`。
- **Windows**：編輯 `windows/DoubaoAutoSend.ahk` 中的 `AllowedExes`，儲存後重新執行腳本。

預設包含：微信（`WeChat` / `微信`）、`QQ`、`Antigravity`、`ChatGPT`、`Grok Bot`、`OpenCode`、`Gemini`（Windows 版額外包含 `msedge.exe`、`chrome.exe`、`DingTalk.exe`、`Feishu.exe`）。

---

## 常見問題

**1. 為什麼只在白名單軟體中生效？**  
避免在寫程式、輸入終端機指令或編輯文件時意外送出或換行。

**2. 辨識完發現錯字，如何臨時取消傳送？**  
在等待期間按下任意鍵（例如 `Esc`、退格）或點擊滑鼠左鍵即可立即取消。

**3. 隱私與安全性如何？**  
完全本機執行、零網路請求，不收集或上傳任何文字與帳號資訊。輔助使用權限僅用於偵測語音結束並送出 Enter 鍵。

---

## License

[MIT](../LICENSE)
