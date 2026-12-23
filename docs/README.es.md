<p align="center">
  <a href="../README.md">简体中文</a> ·
  <a href="./README.en.md">English</a> ·
  <a href="./README.zh-TW.md">繁體中文</a> ·
  <a href="./README.ja.md">日本語</a> ·
  <a href="./README.ko.md">한국어</a> ·
  <strong>Español</strong> ·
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

Una utilidad ligera de código abierto que añade **«envío automático con Enter tras dictado por voz»** a **Doubao Input Method** en macOS y Windows.

---

## Características principales

- **Detección de doble motor (macOS)**: Supervisa directamente la barra flotante de voz de Doubao (`layer = 2147483628`) y la combina con `cghidEventTap` para capturar el texto previo y permitir cancelación instantánea, incluso si Doubao intercepta la tecla `Fn`.
- **Doble botón lateral del ratón**:
  - **Botón delantero** (macOS `Button 4` / Windows `XButton2`): mantener pulsado para dictar y soltar para enviar automáticamente;
  - **Botón trasero** (macOS `Button 3` / Windows `XButton1`): clic para iniciar grabación y otro clic para detener y enviar automáticamente;
  - Bloquea la navegación «Adelante / Atrás» del navegador e incluye interruptor propio en la barra de menú / bandeja.
- **No intrusivo**: No secuestra el micrófono ni el reconocimiento de voz; mantiene intactas la corrección inteligente y la puntuación automática de Doubao.
- **Icono nativo en la barra de menú (macOS)**: Iconos vectoriales SF Symbols (`waveform.and.mic` / `waveform` / `mic.slash`) compatibles con modo claro/oscuro y estados de espera, grabación y pausa.
- **Retraso configurable**: macOS ofrece `0s (Instantáneo)` / `0.1s (Predeterminado)` / `0.45s (Rápido)` / `0.8s (Estándar)`; Windows añade `1.2s (Seguro)`.
- **Protección contra envíos accidentales**:
  - Nunca envía mientras la tecla de voz siga pulsada; volver a pulsarla cancela el envío pendiente.
  - Solo funciona en aplicaciones de chat / IA incluidas en la lista blanca.
  - Pulsa cualquier tecla (p. ej., `Esc` o `Retroceso`) o haz clic izquierdo para cancelar al instante.
  - Ignora pulsaciones cortas (`< 0.35s`).
- **Inicio automático con un clic (macOS)**: Actívalo o desactívalo desde la barra de menú mediante `LaunchAgent`.
- **Ultraligero**: Un solo archivo Swift nativo (~`128 KB` compilado) con uso de CPU en reposo cercano al `0.0%`.

---

## Estructura del proyecto

```text
DoubaoAutoSend/
├── macos/
│   ├── DoubaoAutoSend.swift   # Código fuente Swift nativo (sin dependencias)
│   └── build.sh               # Script de compilación
├── windows/
│   └── DoubaoAutoSend.ahk     # Script AutoHotkey v2 para Windows
├── docs/                      # Documentación multilingüe
├── LICENSE                    # Licencia MIT
└── README.md                  # Documentación en chino simplificado
```

---

## Inicio rápido (macOS)

> Diseñado para Doubao Input Method en macOS usando mantener pulsada la tecla **`Fn`**.

1. **Compilar**
   ```bash
   chmod +x macos/build.sh
   ./macos/build.sh
   ```
2. **Ejecutar**
   ```bash
   nohup ./DoubaoAutoSend >/tmp/doubao-autosend.log 2>&1 &
   ```
3. **Conceder permiso**  
   En el primer inicio, ve a **Ajustes del Sistema → Privacidad y seguridad → Accesibilidad** y activa `DoubaoAutoSend`.
4. **Control desde la barra de menú**  
   Haz clic en el icono de onda y micrófono para ver el estado, cambiar el retraso, activar el inicio automático, pausar o salir.

---

## Inicio rápido (Windows)

> Diseñado para Doubao Input Method en Windows con la tecla de voz predeterminada **`Alt derecho` (`RAlt`)**.

1. Instala [AutoHotkey v2](https://www.autohotkey.com/).
2. Haz doble clic en `windows/DoubaoAutoSend.ahk`.
3. Haz clic derecho en el icono de la bandeja del sistema para cambiar el retraso, pausar o salir.

---

## Personalizar la lista blanca

- **macOS**: Edita `Config.allowedAppNames` en `macos/DoubaoAutoSend.swift` y vuelve a ejecutar `./macos/build.sh`.
- **Windows**: Edita `AllowedExes` en `windows/DoubaoAutoSend.ahk`, guarda y reinicia el script.

Por defecto incluye: `WeChat` / `微信`, `QQ`, `Antigravity`, `ChatGPT`, `Grok Bot`, `OpenCode` y `Gemini` (Windows añade `msedge.exe`, `chrome.exe`, `DingTalk.exe` y `Feishu.exe`).

---

## Preguntas frecuentes

**1. ¿Por qué solo funciona en apps de la lista blanca?**  
Para evitar pulsaciones accidentales de Enter al programar, usar la terminal o escribir documentos.

**2. ¿Cómo cancelo un envío si veo un error?**  
Mientras espera para enviar, pulsa cualquier tecla (`Esc`, `Retroceso`, etc.) o haz clic izquierdo para cancelar al instante.

**3. ¿Es seguro para mi privacidad?**  
Se ejecuta 100 % en local, sin solicitudes de red. El permiso de Accesibilidad solo se usa para detectar el fin del dictado y pulsar Enter.

---

## License

[MIT](../LICENSE)
