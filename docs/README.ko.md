<p align="center">
  <a href="../README.md">简体中文</a> ·
  <a href="./README.en.md">English</a> ·
  <a href="./README.zh-TW.md">繁體中文</a> ·
  <a href="./README.ja.md">日本語</a> ·
  <strong>한국어</strong> ·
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

**Doubao Input Method(豆包 입력기)**(macOS / Windows)에 「음성 입력 완료 → 자동 Enter 전송」 기능을 추가해 주는 경량 오픈소스 도구입니다.

---

## 주요 기능

- **듀얼 엔진 감지(macOS)**: 메인 엔진이 Doubao 전용 음성 플로팅 바(`layer = 2147483628`)를 직접 감시하고, `cghidEventTap`이 입력 스냅샷과 즉시 취소 기능을 보조합니다. `Fn` 이벤트가 하위 레이어에서 삼켜져도 안정적으로 동작합니다.
- **마우스 양쪽 측면 버튼 지원**:
  - **앞쪽 버튼**(macOS `Button 4` / Windows `XButton2`): 길게 눌러 말하고 떼면 자동 전송;
  - **뒤쪽 버튼**(macOS `Button 3` / Windows `XButton1`): 한 번 클릭해 녹음 시작, 다시 클릭해 종료 후 자동 전송(긴 문장도 편하게);
  - 브라우저 앞으로/뒤로 가기 동작을 자동 차단하며, 메뉴 막대/트레이에서 개별 토글할 수 있습니다.
- **비침투 방식**: 마이크를 점유하거나 음성 인식을 가로채지 않으므로 Doubao의 스마트 교정과 문장부호 보완 기능이 그대로 유지됩니다.
- **네이티브 메뉴 막대 아이콘(macOS)**: SF Symbols(`waveform.and.mic` / `waveform` / `mic.slash`)를 사용하여 라이트/다크 모드와 대기·녹음·일시중지 상태를 자동으로 표시합니다.
- **전송 지연 프리셋**: macOS는 `0초 (즉시)` / `0.1초 (기본)` / `0.45초 (빠름)` / `0.8초 (표준)`, Windows는 `1.2초 (안정)`까지 지원합니다.
- **오전송 방지 안전장치**:
  - 음성 키를 놓기 전에는 절대 전송하지 않으며, 다시 누르면 대기 중인 전송을 즉시 취소합니다.
  - 허용 목록(화이트리스트)에 등록된 채팅 / AI 앱에서만 작동합니다.
  - 전송 대기 중 아무 키(`Esc`, `Backspace` 등)나 마우스 왼쪽 클릭으로 즉시 취소할 수 있습니다.
  - 짧은 탭(`< 0.35초`)은 무시합니다.
- **원클릭 자동 시작(macOS)**: 메뉴 막대에서 `LaunchAgent` 기반 로그인 시 자동 실행을 간편하게 켜고 끌 수 있습니다.
- **초경량**: 단일 네이티브 Swift 소스 파일, 컴파일 크기 약 `128 KB`, 대기 시 CPU 사용률 거의 `0.0%`.

---

## 프로젝트 구조

```text
DoubaoAutoSend/
├── macos/
│   ├── DoubaoAutoSend.swift   # macOS 네이티브 Swift 소스 (외부 의존성 없음)
│   └── build.sh               # 원클릭 빌드 스크립트
├── windows/
│   └── DoubaoAutoSend.ahk     # Windows AutoHotkey v2 스크립트
├── docs/                      # 다국어 README
├── LICENSE                    # MIT 라이선스
└── README.md                  # 중국어(간체) README
```

---

## macOS 빠른 시작

> macOS용 Doubao Input Method의 **`Fn`** 길게 누르기 음성 입력에 맞춰져 있습니다.

1. **빌드**
   ```bash
   chmod +x macos/build.sh
   ./macos/build.sh
   ```
2. **실행**
   ```bash
   nohup ./DoubaoAutoSend >/tmp/doubao-autosend.log 2>&1 &
   ```
3. **권한 허용**  
   최초 실행 시 **시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용**에서 `DoubaoAutoSend`를 활성화하세요.
4. **메뉴 막대 제어**  
   우측 상단 파형 마이크 아이콘을 클릭해 상태 확인, 지연 시간 변경, 자동 시작 토글, 일시중지 및 종료가 가능합니다.

---

## Windows 빠른 시작

> Windows용 Doubao Input Method의 기본 음성 키 **`오른쪽 Alt` (`RAlt`)** 에 맞춰져 있습니다.

1. [AutoHotkey v2](https://www.autohotkey.com/)를 설치합니다.
2. `windows/DoubaoAutoSend.ahk`를 더블 클릭해 실행합니다.
3. 시스템 트레이 아이콘을 우클릭하여 지연 프리셋 변경, 일시중지, 종료를 할 수 있습니다.

---

## 허용 목록 사용자화

- **macOS**: `macos/DoubaoAutoSend.swift`의 `Config.allowedAppNames`를 수정한 뒤 `./macos/build.sh`를 다시 실행하세요.
- **Windows**: `windows/DoubaoAutoSend.ahk`의 `AllowedExes`를 수정하고 스크립트를 다시 실행하세요.

기본 포함 앱: `WeChat` / `微信`, `QQ`, `Antigravity`, `ChatGPT`, `Grok Bot`, `OpenCode`, `Gemini` (Windows는 `msedge.exe`, `chrome.exe`, `DingTalk.exe`, `Feishu.exe` 추가 포함).

---

## 자주 묻는 질문

**1. 왜 허용 목록 앱에서만 작동하나요?**  
코딩, 터미널 명령 입력, 문서 작성 중 실수로 전송되거나 줄바꿈되는 것을 방지하기 위해서입니다.

**2. 오타를 발견했을 때 전송을 취소하려면?**  
전송 대기 중 아무 키(`Esc`, `Backspace` 등)를 누르거나 마우스 왼쪽 버튼을 클릭하면 즉시 취소됩니다.

**3. 개인정보는 안전한가요?**  
100% 로컬에서 실행되며 네트워크 요청이 전혀 없습니다. 손쉬운 사용 권한은 음성 입력 종료 감지와 Enter 입력에만 사용됩니다.

---

## License

[MIT](../LICENSE)
