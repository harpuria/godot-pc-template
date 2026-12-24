# PC 배포 안내

실행 파일 빌드부터 코드 서명·공증·스토어 업로드까지의 준비 절차를 다룬다. 템플릿 자체의 실제 검증 범위는 [검증 기록](template/VALIDATION.md)을 참고하며, 서명 인증서와 스토어 계정은 게임별로 별도 준비한다.

## 공통 준비 절차

1. **Godot 4.7.2 Standard**와 **4.7.2 PC export templates**를 설치한다(**Editor → Manage Export Templates**).
2. `config/game.cfg`에서 게임 이름, 숫자 버전, 고정 세이브 폴더(`data_directory`), 실행 파일명, macOS 번들 ID, `main_scene="res://game/main.tscn"`을 설정한다(아이콘 교체는 [자주 하는 작업](HOWTO.md#앱-아이콘-바꾸기) 참고).
3. 예제 폴더(`examples/`)는 기본값 `[export] exclude_demo=true`로 빌드에서 빠진다. 게임에서 읽는 JSON·CSV 파일은 `extra_include_filter`에 추가한다.
4. 아래 명령으로 프로젝트 설정과 프리셋을 갱신한다.

```bash
godot --headless --path . --script res://tools/configure.gd
```

5. 생성된 실행 파일로 각 OS에서 첫 실행, 저장·불러오기, 입력·화면 설정, 종료 흐름을 점검한다.

> `configure.gd`가 `build/` 하위 출력 폴더를 생성하므로, 새로 클론한 저장소에서 `configure.gd` 없이 바로 export하면 `"The given export path doesn't exist"` 오류가 발생한다.

## 기본 Export Preset

| 프리셋 이름 | 채널 feature | 기본 출력 경로 |
| --- | --- | --- |
| `Windows Standalone` | `standalone` | `build/windows/standalone/pc-template.exe` 및 `.pck` |
| `Windows Itch` | `itch` | `build/windows/itch/pc-template.exe` 및 `.pck` |
| `Windows Steam` | `steam` | `build/windows/steam/pc-template.exe` 및 `.pck` |
| `macOS Standalone` | `standalone` | `build/macos/standalone/pc-template.zip` |
| `macOS Itch` | `itch` | `build/macos/itch/pc-template.zip` |
| `macOS Steam` | `steam` | `build/macos/steam/pc-template.zip` |

`executable_name`을 변경하고 `configure.gd`를 실행하면 출력 파일명도 함께 바뀐다. Windows는 `.pck` 파일(및 추가 네이티브 라이브러리)이 실행 파일 옆에 생성되므로 실행 파일만 따로 복사하지 말고 **폴더 전체**를 배포한다([Godot Windows export 문서](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html)).

## Windows

기본 아키텍처는 `x86_64`다(ARM64 빌드가 필요하면 별도 프리셋과 템플릿·라이브러리 검증이 필요).

```bash
godot --headless --path . --export-debug "Windows Standalone"
godot --headless --path . --export-release "Windows Standalone"
godot --headless --path . --export-release "Windows Itch"
godot --headless --path . --export-release "Windows Steam"
```

- 사용자 PC에는 Godot 설치가 필요 없다. Windows 실기기에서 실행·세이브 경로·종료·게임패드 동작을 직접 확인하고, 실제 검증한 최소 OS·GPU 사양만 스토어에 기재한다.
- 코드 서명(`codesign/enable`) 기본값은 `false`다. 미서명 `.exe`를 웹 브라우저로 내려받으면 Windows SmartScreen("Windows의 PC 보호") 경고가 뜰 수 있으므로, 서명 전 배포 시에는 실행 안내를 함께 적는다.
- 공개 배포용 Authenticode 서명은 인증서와 Windows SDK `SignTool`을 준비해 프리셋에 연결하며, 인증서·암호는 환경 변수나 Godot 자격 증명 저장소에만 두고 Git에 커밋하지 않는다([Godot Windows 서명 문서](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html#code-signing)).

## macOS

기본 아키텍처는 Intel(`x86_64`)과 Apple Silicon(`arm64`)을 모두 지원하는 `universal`이며, 앱 번들의 실행 권한이 유지되도록 `.zip`으로 내보낸다([Godot macOS export 문서](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html)).

```bash
godot --headless --path . --export-debug "macOS Standalone"
godot --headless --path . --export-release "macOS Standalone"
godot --headless --path . --export-release "macOS Itch"
godot --headless --path . --export-release "macOS Steam"
```

- 기본 프리셋은 로컬 테스트용 **Built-in ad-hoc 서명** 및 **공증(Notarization) 비활성** 상태다.
- 웹 브라우저로 내려받은 ZIP에는 격리(`quarantine`) 속성이 붙어 미공증 앱 실행이 Gatekeeper에 차단된다(최신 macOS에서는 우클릭 열기도 막혀 **시스템 설정 → 개인정보 보호 및 보안 → 그래도 열기**를 거쳐야 함). 공개 다운로드 배포 시에는 Apple Developer ID 서명·공증·티켓 스탬핑(stapling)을 거친 뒤 다른 Mac에서 실행을 확인한다([Godot macOS 서명·공증 문서](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html#code-signing-and-notarization)).
- `.app` 번들 및 내부 바이너리 이름은 `executable_name`이 아니라 `[app] name`을 따르므로, Steamworks의 macOS 실행 경로(Launch Option)에는 이 `.app` 이름을 지정한다.

## Linux / Steam Deck (선택)

템플릿은 Linux preset을 기본으로 만들지 않는다. 필요하면 **Project → Export**에서 **Add → Linux** preset을 6번 이후에 추가한다. `configure.gd`는 0~5번만 관리하므로 추가한 preset의 이름·`custom_features`(`standalone`/`itch`/`steam`)·`include_filter`·`exclude_filter`·출력 경로는 Windows preset을 참고해 직접 맞춘다. 아키텍처는 `x86_64`이며, Steam Deck도 `x86_64` Linux라 Proton 없이 네이티브로 실행된다.

```bash
godot --headless --path . --export-debug "Linux Standalone"
godot --headless --path . --export-release "Linux Standalone"
godot --headless --path . --export-release "Linux Itch"
godot --headless --path . --export-release "Linux Steam"
```

- 직접 압축해 배포할 때는 실행 권한(`+x`)이 보존되는 `.tar.gz`를 쓰거나 `chmod +x` 안내를 덧붙인다.
- Steam 배포 시에는 Steamworks에서 Linux Launch Option과 **Steam Linux Runtime** 설정을 확인한다.
- Linux 데스크톱과 Steam Deck(게임 모드, 게임패드, 1280×800 화면)에서 실행을 점검한다(기본 세이브 위치: `~/.local/share/<data_directory>`).

## 단독 배포 (Standalone)

스토어 없이 웹사이트나 직접 링크로 배포할 때는 `Standalone` 프리셋 산출물(Windows 폴더 또는 macOS ZIP)을 전달한다. 스토어 서비스는 자동으로 비활성(`available = false`) 처리되고 로컬 저장·설정·입력만으로 동작하며, 설치 폴더에 쓰기 권한이 없어도 `user://` 경로에 정상 저장된다.

게임 조작 안내와 `third_party/` 라이선스 고지문을 함께 동봉한다(자동 업데이터·설치 마법사·DRM은 필요 시 별도 구성).

## itch.io 배포

itch.io는 별도 런타임 SDK가 필요 없다. `Itch` 프리셋으로 빌드한 Windows 폴더(또는 압축본)와 macOS ZIP을 웹에서 직접 올리거나 `butler`로 업로드한다(`user/game`을 본인 프로젝트 경로로 변경).

```bash
butler push build/windows/itch user/game:windows --userversion 0.1.0
butler push build/macos/itch/pc-template.zip user/game:mac --userversion 0.1.0
```

`--userversion`은 `config/game.cfg`의 `[app] version`과 맞추고, 채널 이름에는 `windows`·`mac`처럼 OS가 드러나는 이름을 쓴다. 업로드 후 itch.io 앱 설치와 웹 브라우저 다운로드를 각각 확인한다([butler 문서](https://itch.io/docs/butler/pushing.html)).

## Steam 배포

`Steam` 프리셋으로 빌드하고 Steamworks에서 OS별 Depot과 Launch Option을 설정한다. Steam 스토어를 통한 배포 자체는 SDK 없이도 가능하며, 업적·리더보드·오버레이 연동이 필요할 때만 [Steam 켜기](STEAM.md#steam-켜기)에 따라 GodotSteam을 설치하고 내장 Adapter를 켠다. 이때 `macOS Steam` preset에는 Steam 라이브러리용 entitlement가 들어가며, Developer ID 서명은 Xcode codesign으로 한다([macOS 서명](STEAM.md#macos-서명)).

SteamPipe 업로드용 VDF 예시는 [SteamPipe 업로드 예시](distribution/README.md)에 있다(macOS는 ZIP이 아니라 압축을 푼 `.app` 번들을 Depot 폴더에 배치해야 함).

Steam Deck 호환성 등급(Verified)을 목표로 할 때 게임에서 추가로 챙길 항목(템플릿은 1280×800 화면 확장, 패드 UI 탐색, 일시 정지·종료 흐름까지 기본 제공):

- 모든 메뉴·설정·문자 입력을 패드만으로 조작할 수 있어야 한다(문자 입력이 있으면 Steam 화상 키보드 API 연동).
- 패드 조작 중에는 키보드 키 이름 대신 컨트롤러 버튼 아이콘을 표시한다(`InputManager.device_changed`, `slot_events()` 활용).
- 1280×800 화면에서 가독성이 떨어지지 않도록 Theme 글꼴 크기를 확보한다.
- 외부 런처나 첫 실행 시 키보드 전용 입력을 요구하지 않는다.

비공개 베타 브랜치에서 설치·업데이트·클라우드·오프라인 실행을 먼저 검증한 뒤 공개 브랜치로 전환한다([SteamPipe 공식 문서](https://partner.steamgames.com/doc/sdk/uploading)).

## 출시 점검표

### 공통 점검

- [ ] `config/game.cfg`의 게임 이름, 버전, `data_directory`, `executable_name`, `macos_bundle`이 게임 값이고 `com.example.*`가 없다.
- [ ] 아이콘을 게임 리소스로 교체했다([앱 아이콘 바꾸기](HOWTO.md#앱-아이콘-바꾸기)).
- [ ] 각 대상 OS에서 Debug와 Release 빌드를 직접 실행했고, Release 빌드에서 Mock이 비활성화된다.
- [ ] 신규 유저 상태와 기존 세이브 파일 마이그레이션, 저장 실패 시 대화상자 동작을 확인했다.
- [ ] 패키지 안에 `config/game.cfg`, 게임 데이터, `third_party/*.txt` 라이선스 고지는 포함되고 `addons/godot_ai`, `tests`, `tools`, 문서, 로컬 비밀 파일은 제외되었다.
- [ ] 불필요한 작업용 에셋을 `extra_exclude_filter`로 걸러냈다(모든 프리셋이 `all_resources` 모드를 쓴다).

### 플랫폼·스토어별 점검

- [ ] **Windows:** `.exe` + `.pck` + 네이티브 DLL을 폴더째 배포하고, 서명 여부와 SmartScreen 안내를 정했다.
- [ ] **macOS:** `.app` 권한, 서명·공증, Universal 실행을 확인했다.
- [ ] **Linux(preset을 추가한 경우):** 실행 권한과 Steam Deck 구동을 확인했다.
- [ ] **itch.io:** 앱 설치와 웹 브라우저 다운로드를 각각 확인했다.
- [ ] **Steam:** 비공개 베타 브랜치에서 설치·업데이트·클라우드·오프라인 실행을 확인했다. GodotSteam을 켰다면 [실기기 점검](STEAM.md#실기기-점검)도 마쳤다.
- [ ] **Steam 외 채널:** Steam 전용 플러그인이 `steam_only_filter`(기본 `addons/godotsteam/*`)로 빠졌다.

### 기록할 것

[게임 문서](game/README.md)의 "검증·출시 기록"에 아래 내용을 남긴다.

- [ ] 날짜, 게임 버전과 commit, 사용한 엔진·도구 버전
- [ ] 직접 확인한 OS·기기와 결과
- [ ] 확인하지 못한 항목과 이유
- [ ] 서명·공증·업로드한 채널
