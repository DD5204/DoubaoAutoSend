<p align="center">
  <a href="../README.md">简体中文</a> ·
  <a href="./README.en.md">English</a> ·
  <a href="./README.zh-TW.md">繁體中文</a> ·
  <strong>日本語</strong> ·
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

**Doubao Input Method（豆包入力法）**（macOS / Windows）に「音声入力終了 → 自動で Enter 送信」を追加する軽量オープンソースツールです。

---

## 主な機能

- **デュアルエンジン検知（macOS）**：メインエンジンで Doubao 専用の音声フローティングバー（`layer = 2147483628`）を直接監視し、`cghidEventTap` で入力スナップショット取得と手動キャンセルを補助。`Fn` キーイベントが下層で消費されても安定動作します。
- **マウス両サイドボタン対応**：
  - **前側ボタン**（macOS `Button 4` / Windows `XButton2`）：長押しで音声入力、離すと自動送信；
  - **後側ボタン**（macOS `Button 3` / Windows `XButton1`）：1回クリックで録音開始、もう一度クリックで停止して自動送信（長文でも疲れません）；
  - ブラウザの「進む / 戻る」動作を自動で抑制し、メニューバー / トレイからオン・オフ可能です。
- **非侵入・マイク非占有**：音声認識に干渉しないため、Doubao 本来の自動校正や句読点補完をそのまま利用できます。
- **ネイティブメニューバーアイコン（macOS）**：SF Symbols（`waveform.and.mic` / `waveform` / `mic.slash`）を使用し、ライト/ダークモードおよび待機・録音・一時停止状態に自動対応します。
- **送信遅延プリセット**：macOS は `0秒 (即時)` / `0.1秒 (標準・デフォルト)` / `0.45秒 (高速)` / `0.8秒 (安定)`、Windows はさらに `1.2秒 (慎重)` を選択可能。
- **誤送信防止ガード**：
  - 音声キーを離す前は絶対に送信しません。押し直すと保留中の送信を即キャンセルします。
  - ホワイトリスト登録済みのチャット / AI アプリでのみ動作し、エディタやターミナルでは誤動作しません。
  - 待機中に任意のキー（`Esc`、`Backspace` など）または左クリックで即座にキャンセル可能です。
  - 短押し（`< 0.35秒`）は無視します。
- **ワンクリック自動起動（macOS）**：メニューバーの「ログイン時に起動」から `LaunchAgent` を簡単に切り替えられます。
- **超軽量**：単一ファイルのネイティブ Swift ソース。バイナリサイズは約 `128 KB`、待機時 CPU 使用率はほぼ `0.0%` です。

---

## ディレクトリ構成

```text
DoubaoAutoSend/
├── macos/
│   ├── DoubaoAutoSend.swift   # macOS ネイティブ Swift ソース（外部依存ゼロ）
│   └── build.sh               # ビルドスクリプト
├── windows/
│   └── DoubaoAutoSend.ahk     # Windows AutoHotkey v2 スクリプト
├── docs/                      # 多言語ドキュメント
├── LICENSE                    # MIT ライセンス
└── README.md                  # 簡体字中国語 README
```

---

## macOS クイックスタート

> macOS 版 Doubao Input Method の **`Fn`** 長押し音声入力に対応しています。

1. **ビルド**
   ```bash
   chmod +x macos/build.sh
   ./macos/build.sh
   ```
2. **起動**
   ```bash
   nohup ./DoubaoAutoSend >/tmp/doubao-autosend.log 2>&1 &
   ```
3. **権限の許可**  
   初回起動時に **システム設定 → プライバシーとセキュリティ → アクセシビリティ** で `DoubaoAutoSend` をオンにしてください。
4. **メニューバー操作**  
   右上の波形マイクアイコンから、状態確認・遅延変更・自動起動のオン/オフ・一時停止・終了を行えます。

---

## Windows クイックスタート

> Windows 版 Doubao Input Method のデフォルト音声キー **`右 Alt`（`RAlt`）** に対応しています。

1. [AutoHotkey v2](https://www.autohotkey.com/) をインストールします。
2. `windows/DoubaoAutoSend.ahk` をダブルクリックして起動します。
3. タスクトレイアイコンを右クリックすると、遅延設定・一時停止・終了を行えます。

---

## ホワイトリストのカスタマイズ

- **macOS**：`macos/DoubaoAutoSend.swift` の `Config.allowedAppNames` を編集し、`./macos/build.sh` を再実行します。
- **Windows**：`windows/DoubaoAutoSend.ahk` の `AllowedExes` を編集し、スクリプトを再起動します。

初期設定には `WeChat` / `微信`、`QQ`、`Antigravity`、`ChatGPT`、`Grok Bot`、`OpenCode`、`Gemini`（Windows 版はさらに `msedge.exe`、`chrome.exe`、`DingTalk.exe`、`Feishu.exe`）が含まれます。

---

## よくある質問

**1. なぜホワイトリストのアプリでのみ動作するのですか？**  
コード作成やターミナル操作、ドキュメント編集中に誤って送信・改行されるのを防ぐためです。

**2. 誤字を見つけたときに自動送信をキャンセルするには？**  
送信待機中に任意のキー（`Esc` や `Backspace` など）を押すか、左クリックすると即座にキャンセルされます。

**3. プライバシーは安全ですか？**  
完全にローカルで動作し、外部への通信は一切ありません。アクセシビリティ権限は音声入力終了の検知と Enter 送信のみに使用されます。

---

## License

[MIT](../LICENSE)
