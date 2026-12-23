<p align="center">
  <a href="../README.md">简体中文</a> ·
  <a href="./README.en.md">English</a> ·
  <a href="./README.zh-TW.md">繁體中文</a> ·
  <a href="./README.ja.md">日本語</a> ·
  <a href="./README.ko.md">한국어</a> ·
  <a href="./README.es.md">Español</a> ·
  <a href="./README.fr.md">Français</a> ·
  <strong>Deutsch</strong>
</p>

<p align="center">
  <img src="../assets/banner.png" alt="DoubaoAutoSend" width="100%" />
</p>

# DoubaoAutoSend

![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-blue)
![License](https://img.shields.io/badge/license-MIT-green)
![Dependencies](https://img.shields.io/badge/dependencies-zero-brightgreen)

Ein schlankes Open-Source-Tool, das **Doubao Input Method** unter macOS und Windows um **„Automatisches Senden per Eingabetaste nach Spracheingabe“** erweitert.

---

## Hauptfunktionen

- **Dual-Engine-Erkennung (macOS)**: Überwacht direkt die dedizierte Doubao-Sprachleiste (`layer = 2147483628`) kombiniert mit `cghidEventTap` für frühe Eingabe-Snapshots und sofortigen manuellen Abbruch – zuverlässig selbst dann, wenn Doubao `Fn`-Ereignisse auf tieferer Ebene abfängt.
- **Beide seitlichen Maustasten**:
  - **Vordere Taste** (macOS `Button 4` / Windows `XButton2`): halten zum Diktieren, loslassen zum automatischen Senden;
  - **Hintere Taste** (macOS `Button 3` / Windows `XButton1`): einmal klicken zum Starten, erneut klicken zum Stoppen und automatischen Senden;
  - Unterdrückt Vor-/Zurück-Navigation im Browser und lässt sich über Menüleiste / Tray einzeln umschalten.
- **Nicht-invasiv**: Greift nicht auf das Mikrofon oder die Spracherkennung zu; die intelligente Korrektur und Zeichensetzung von Doubao bleiben vollständig erhalten.
- **Natives Menüleisten-Symbol (macOS)**: SF Symbols (`waveform.and.mic` / `waveform` / `mic.slash`) mit automatischer Anpassung an Hell-/Dunkelmodus und Statusanzeige (Bereit, Aufnahme, Pausiert).
- **Konfigurierbare Verzögerung**: macOS bietet `0s (Sofort)` / `0.1s (Standard)` / `0.45s (Schnell)` / `0.8s (Normal)`; Windows bietet zusätzlich `1.2s (Sicher)`.
- **Schutz vor versehentlichem Senden**:
  - Sendet niemals, solange die Sprachtaste gedrückt ist; erneutes Drücken bricht den ausstehenden Versand ab.
  - Nur in freigegebenen Chat-/KI-Apps aktiv.
  - Ein Druck auf eine beliebige Taste (z. B. `Esc`, `Rücktaste`) oder ein Linksklick bricht sofort ab.
  - Kurze Tipps (`< 0.35s`) werden ignoriert.
- **Autostart per Klick (macOS)**: Direkt über die Menüleiste via `LaunchAgent` umschaltbar.
- **Ultraleicht**: Eine einzige native Swift-Datei (~`128 KB` kompiliert), CPU-Last im Leerlauf nahe `0.0 %`.

---

## Projektstruktur

```text
DoubaoAutoSend/
├── macos/
│   ├── DoubaoAutoSend.swift   # Nativer macOS-Swift-Quellcode (ohne Abhängigkeiten)
│   └── build.sh               # Build-Skript
├── windows/
│   └── DoubaoAutoSend.ahk     # Windows AutoHotkey v2 Skript
├── docs/                      # Mehrsprachige Dokumentation
├── LICENSE                    # MIT-Lizenz
└── README.md                  # Chinesische (vereinfacht) README
```

---

## Schnellstart (macOS)

> Entwickelt für Doubao Input Method unter macOS mit Halten der **`Fn`**-Taste.

1. **Kompilieren**
   ```bash
   chmod +x macos/build.sh
   ./macos/build.sh
   ```
2. **Starten**
   ```bash
   nohup ./DoubaoAutoSend >/tmp/doubao-autosend.log 2>&1 &
   ```
3. **Berechtigung erteilen**  
   Aktivieren Sie beim ersten Start unter **Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen** den Eintrag `DoubaoAutoSend`.
4. **Steuerung über die Menüleiste**  
   Über das Wellenform-Mikrofon-Symbol oben rechts lassen sich Status prüfen, Verzögerung wählen, Autostart umschalten, pausieren oder beenden.

---

## Schnellstart (Windows)

> Entwickelt für die Standard-Sprachtaste **`Rechts-Alt` (`RAlt`)** von Doubao Input Method unter Windows.

1. [AutoHotkey v2](https://www.autohotkey.com/) installieren.
2. `windows/DoubaoAutoSend.ahk` per Doppelklick starten.
3. Rechtsklick auf das Infobereich-Symbol für Verzögerungsstufen, Pause oder Beenden.

---

## Whitelist anpassen

- **macOS**: `Config.allowedAppNames` in `macos/DoubaoAutoSend.swift` bearbeiten und `./macos/build.sh` erneut ausführen.
- **Windows**: `AllowedExes` in `windows/DoubaoAutoSend.ahk` bearbeiten, speichern und das Skript neu laden.

Standardmäßig enthalten: `WeChat` / `微信`, `QQ`, `Antigravity`, `ChatGPT`, `Grok Bot`, `OpenCode` und `Gemini` (Windows zusätzlich `msedge.exe`, `chrome.exe`, `DingTalk.exe` und `Feishu.exe`).

---

## FAQ

**1. Warum ist es nur in Whitelist-Apps aktiv?**  
Um versehentliches Drücken von Enter beim Programmieren, im Terminal oder in Dokumenten zu verhindern.

**2. Wie breche ich das Senden bei einem Tippfehler ab?**  
Drücken Sie während der Wartezeit eine beliebige Taste (`Esc`, `Rücktaste` usw.) oder klicken Sie links mit der Maus.

**3. Ist das datenschutzfreundlich?**  
Läuft zu 100 % lokal ohne Netzwerkzugriffe. Die Bedienungshilfen-Berechtigung wird ausschließlich zum Erkennen des Diktatendes und zum Senden der Eingabetaste verwendet.

---

## License

[MIT](../LICENSE)
