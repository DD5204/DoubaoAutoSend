<p align="center">
  <a href="../README.md">简体中文</a> ·
  <a href="./README.en.md">English</a> ·
  <a href="./README.zh-TW.md">繁體中文</a> ·
  <a href="./README.ja.md">日本語</a> ·
  <a href="./README.ko.md">한국어</a> ·
  <a href="./README.es.md">Español</a> ·
  <strong>Français</strong> ·
  <a href="./README.de.md">Deutsch</a>
</p>

<p align="center">
  <img src="../assets/banner.png" alt="DoubaoAutoSend" width="100%" />
</p>

# DoubaoAutoSend

![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-blue)
![License](https://img.shields.io/badge/license-MIT-green)
![Dependencies](https://img.shields.io/badge/dependencies-zero-brightgreen)

Un utilitaire léger et open source qui ajoute **« l'envoi automatique avec Entrée après dictée vocale »** à **Doubao Input Method** sur macOS et Windows.

---

## Fonctionnalités clés

- **Détection double moteur (macOS)** : Surveille directement la barre vocale flottante de Doubao (`layer = 2147483628`) en parallèle de `cghidEventTap` pour capturer l'état initial et annuler manuellement, même si Doubao intercepte la touche `Fn`.
- **Double bouton latéral de la souris** :
  - **Bouton avant** (macOS `Button 4` / Windows `XButton2`) : maintenir pour dicter, relâcher pour envoyer automatiquement ;
  - **Bouton arrière** (macOS `Button 3` / Windows `XButton1`) : cliquer pour démarrer l'enregistrement, recliquer pour arrêter et envoyer automatiquement ;
  - Bloque la navigation « Suivant / Précédent » du navigateur et dispose d'un interrupteur dédié.
- **Non intrusif** : Ne détourne ni le micro ni la reconnaissance vocale ; la correction intelligente et la ponctuation de Doubao restent intactes.
- **Icône native dans la barre des menus (macOS)** : Icônes vectorielles SF Symbols (`waveform.and.mic` / `waveform` / `mic.slash`), adaptées aux modes clair/sombre et aux états prêt, enregistrement et pause.
- **Délai configurable** : macOS propose `0s (Instantané)` / `0.1s (Par défaut)` / `0.45s (Rapide)` / `0.8s (Standard)` ; Windows ajoute `1.2s (Prudent)`.
- **Protection contre les envois accidentels** :
  - N'envoie jamais tant que la touche vocale est maintenue ; un nouvel appui annule l'envoi en attente.
  - Actif uniquement dans les applications de chat / IA autorisées.
  - Appuyez sur n'importe quelle touche (ex. `Échap`, `Retour arrière`) ou cliquez avec le bouton gauche pour annuler immédiatement.
  - Ignore les appuis courts (`< 0.35s`).
- **Lancement au démarrage en un clic (macOS)** : Activé ou désactivé depuis la barre des menus via `LaunchAgent`.
- **Ultra-léger** : Un seul fichier Swift natif (~`128 Ko` compilé), consommation CPU au repos proche de `0.0 %`.

---

## Structure du projet

```text
DoubaoAutoSend/
├── macos/
│   ├── DoubaoAutoSend.swift   # Source Swift native (zéro dépendance)
│   └── build.sh               # Script de compilation
├── windows/
│   └── DoubaoAutoSend.ahk     # Script AutoHotkey v2 pour Windows
├── docs/                      # Documentation multilingue
├── LICENSE                    # Licence MIT
└── README.md                  # Documentation en chinois simplifié
```

---

## Démarrage rapide (macOS)

> Compatible avec Doubao Input Method sur macOS avec appui long sur **`Fn`**.

1. **Compiler**
   ```bash
   chmod +x macos/build.sh
   ./macos/build.sh
   ```
2. **Lancer**
   ```bash
   nohup ./DoubaoAutoSend >/tmp/doubao-autosend.log 2>&1 &
   ```
3. **Autoriser l'accès**  
   Au premier lancement, ouvrez **Réglages Système → Confidentialité et sécurité → Accessibilité** et activez `DoubaoAutoSend`.
4. **Contrôle dans la barre des menus**  
   Cliquez sur l'icône micro/onde en haut à droite pour voir l'état, changer le délai, activer le démarrage automatique, mettre en pause ou quitter.

---

## Démarrage rapide (Windows)

> Compatible avec la touche vocale par défaut **`Alt droit` (`RAlt`)** de Doubao Input Method sur Windows.

1. Installez [AutoHotkey v2](https://www.autohotkey.com/).
2. Double-cliquez sur `windows/DoubaoAutoSend.ahk`.
3. Faites un clic droit sur l'icône de la zone de notification pour ajuster le délai, suspendre ou quitter.

---

## Personnaliser la liste blanche

- **macOS** : Modifiez `Config.allowedAppNames` dans `macos/DoubaoAutoSend.swift` puis relancez `./macos/build.sh`.
- **Windows** : Modifiez `AllowedExes` dans `windows/DoubaoAutoSend.ahk`, enregistrez et relancez le script.

Inclus par défaut : `WeChat` / `微信`, `QQ`, `Antigravity`, `ChatGPT`, `Grok Bot`, `OpenCode` et `Gemini` (Windows inclut aussi `msedge.exe`, `chrome.exe`, `DingTalk.exe` et `Feishu.exe`).

---

## FAQ

**1. Pourquoi uniquement dans les applications autorisées ?**  
Pour éviter tout appui accidentel sur Entrée dans un éditeur de code, un terminal ou un document.

**2. Comment annuler un envoi en cas de faute ?**  
Pendant l'attente, appuyez sur n'importe quelle touche (`Échap`, `Retour arrière`, etc.) ou faites un clic gauche.

**3. Mes données sont-elles en sécurité ?**  
Exécution 100 % locale, aucune requête réseau. L'autorisation d'Accessibilité sert uniquement à détecter la fin de la dictée et à envoyer la touche Entrée.

---

## License

[MIT](../LICENSE)
