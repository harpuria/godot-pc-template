# 의존성과 라이선스

버전은 임의로 올리지 않으며, 아래의 **채택 BOM**(현재 포함·사용 중)과 **미포함 도구 및 SDK**(게임별 선택 사항)를 구분해 관리한다.

## 채택 BOM — PC Template 0.2.0

| 구성 요소 | 버전 및 출처 | 라이선스 | 현재 상태 |
| --- | --- | --- | --- |
| Godot Engine Standard | `4.7.2.stable.official.ed1daf0bf` ([릴리스](https://godotengine.org/download/archive/4.7.2-stable/), [소스](https://github.com/godotengine/godot/tree/4.7.2-stable)) | MIT + 내장 서드파티 고지 | 프로젝트 고정 엔진 |
| GDScript | Godot 4.7.2 내장 | Godot 라이선스 | 별도 설치 불필요 |
| PC 공통 프레임워크 (`autoload/`, `core/`, `services/`, `ui/`) | `0.2.0` (이 저장소) | [MIT](../LICENSE) | 저장소 내장 |
| Godot AI (`addons/godot_ai/`) | `4.6.2` ([`hi-godot/godot-ai` `v4.6.2`](https://github.com/hi-godot/godot-ai/releases/tag/v4.6.2), 순수 GDScript·네이티브 SDK 없음) | [MIT](../addons/godot_ai/LICENSE) | 에디터 기본 활성화, 모든 export 프리셋에서 제외, 서버 telemetry 끔 |
| PC export templates (Windows / macOS) | `4.7.2` ([공식 아카이브](https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz)) | Godot 및 내장 서드파티 라이선스 | 빌드 환경에 설치(Git 제외) |
| 예제 음원(WAV, `examples/demo/audio/`) / 아이콘(SVG) | 자체 생성 사인파 음원 및 자체 제작 아이콘 | 외부 에셋 라이브러리 무관 | 저장소 내장 |
| 외부 런타임 애드온 / 네이티브 SDK | 없음 | 해당 없음 | 미설치(GodotSteam은 아래 선택 설치) |
| Steam Adapter (`services/store/steam_store_adapter.gd`) | `0.2.0` (이 저장소, GodotSteam 4.24 API 기준) | [MIT](../LICENSE) | 저장소 내장. Steam 채널·`store_enabled=true`·`mode="native"`일 때만 등록 |

버전 및 무결성 세부 기록:

- **Godot 엔진 고정**: 기준 버전은 `.godot-version`과 `GameConfig.ENGINE_VERSION` 두 곳 모두 `4.7.2`다(`configure.gd`와 `write_engine_notices.gd`가 실행 시 일치 여부를 검증). 2026-12-10에 **4.8-stable**이 나왔지만, 2026-12-16 기준 Godot AI 4.6.2의 업스트림 자격 검증(`docs/verification/godot-builds-v1.json`)은 4.7.0·4.7.2만 포함하므로 4.7.2를 유지한다. 엔진 버전을 올릴 때는 Godot AI 지원 범위를 확인하고 모바일 템플릿과 함께 검증한다.
- **Godot AI (`v4.6.2`, 2026-12-16 탑재)**: 커밋 `a41fa126cc115ce23837bbf26101751bc0d6924a`, `godot-ai-v4-plugin.zip` SHA-256 `3b47ea425873a76de25b67d1920913290d5ac59dafdf6a3f84046e53d436b9b3`, 설치 트리 해시(`tree_sha256`) `d2866821e83ec7676d435b5d904b9dc87f8a7d6e6e0c088f53e27abb382d76f6`(345개 파일). 릴리스 `manifest.json`의 RSA 서명을 4.4.2 플러그인에 들어 있던 공개 키로 확인했고, 설치 파일 345개의 해시가 manifest와 모두 일치했다. 아키텍처에 무관한 순수 GDScript 에디터 플러그인이며, 로컬 MCP 연결 시에만 호스트의 `uv`(0.9.25 이상, Python `>=3.11,<3.15`)로 `godot-ai==4.6.2`를 실행한다(`--exclude-newer` `2026-12-15T14:25:37Z`). 4.5.0에서 4.4.2 이하 서버가 대기 프로세스를 확인하기 전에 HTTP 접근 토큰을 보내던 보안 문제가 고쳐졌다. 업스트림 `godot-builds-v1.json`이 Godot **4.7.2**(Linux·macOS·Windows) 자격 검증을 포함한다. 서버 telemetry는 `.mcp.json`·`.codex/config.toml`의 `--disable-telemetry`와 `GODOT_AI_DISABLE_TELEMETRY=1`로 끈다(attach 브리지가 띄우는 서버에도 적용). 에디터 GUI 로드와 회귀 검사는 CI(Linux headless·Xvfb, macOS headless)로 확인한다. `exclude_filter`(`addons/godot_ai/*`)와 `GodotAIStripAutoload`로 배포 패키지에서는 완전히 빠지며, 플러그인 업데이트는 파일 덮어쓰기 대신 에디터 **Godot AI** 독의 **Update**를 사용한다.
- **GodotSteam (`4.24`, 2026-12-16 고정)**: 공식 배포처는 Codeberg [`godotsteam/godotsteam` 릴리스 `v4.24-gde`](https://codeberg.org/godotsteam/godotsteam/releases/tag/v4.24-gde)의 `godotsteam-4.24-gdextension-plugin-4.4.zip`이다(GitHub 저장소는 보관 처리되어 Codeberg를 안내함). MIT 라이선스, Steamworks SDK **1.65**, Godot 4.4 이상, Windows `x86_64`·macOS universal·Linux `x86_64` 라이브러리 포함. 릴리스에 체크섬이 공개되지 않으므로 처음 받은 파일의 SHA-256을 `tools/godotsteam.lock`에 기록해 이후 설치를 고정한다(2026-12-16 macOS에서 `--pin`으로 기록, SHA-256 `d4358888959a03f4df0c71aafbcdca8f34b8cb9d4522aa5c8454f0e9e3debbf7`). Steamworks SDK 접근 계약은 `redistributable_bin`의 파일을 **게임 실행 파일과 함께** 배포하는 것만 허용하므로, 공개 저장소에는 바이너리를 넣지 않고 설치 스크립트로 받는다. 템플릿 CI는 플러그인 없이 Adapter를 가짜 Steam 객체로 검사하며, Godot 4.7.2에서의 실제 로드·Steam 초기화·macOS 서명은 아직 확인하지 않았다.
- **GitHub Actions CI**: Node 24 기반 `actions/checkout@v7`, `actions/cache@v6`, `actions/upload-artifact@v7`(2026-12-16 기준 각 최신 메이저)을 사용한다. Linux(`ubuntu-latest`)와 macOS(`macos-latest`) 두 작업이 같은 `tools/validate.sh`를 실행한다.

## 모바일 템플릿과의 관계

`godot-mobile-template` `0.2.0`(커밋 `b7210d9601360903d970e953dde28948b346dcd3`)의 `SaveManager`, `JsonStore`, `AudioManager`, `SceneManager`, `AppLogger`, 로딩 화면, 데모 음원을 바탕으로 PC 환경에 맞게 확장했다. 모바일 전용 네이티브 애드온, Android/iOS 빌드 설정, 광고·인앱 결제, 모바일 뒤로가기·Safe Area 코드는 가져오지 않았다.

## 배포 시 라이선스 고지

Godot으로 만든 게임을 배포할 때는 엔진 및 내장 서드파티 라이선스 고지를 함께 제공해야 한다([Godot 라이선스 안내](https://godotengine.org/license/)).

- [`GODOT_LICENSE.txt`](../third_party/GODOT_LICENSE.txt): `Engine.get_license_text()` 출력본
- [`GODOT_THIRD_PARTY.txt`](../third_party/GODOT_THIRD_PARTY.txt): `Engine.get_copyright_info()` 및 `Engine.get_license_info()` 출력본

두 파일은 `include_filter`를 통해 `.pck` 리소스에 자동 포함된다. 다만 `.pck` 내부에 들어 있는 것만으로는 플레이어가 열람할 수 없으므로, 게임 내 크레딧·라이선스 화면에 표시하거나 배포 폴더에 텍스트 파일을 함께 동봉해야 한다(외부 에셋·SDK를 추가했다면 해당 라이선스도 별도 고지).

엔진 버전을 변경했을 때 고지 파일을 다시 생성하는 명령:

```bash
godot --headless --path . --script res://tools/write_engine_notices.gd
```

## 미포함 도구 및 SDK (Deferred)

| 후보 도구 / SDK | 용도 | 상태 및 비고 |
| --- | --- | --- |
| GodotSteam GDExtension (`addons/godotsteam/`) | Steam 업적·리더보드·오버레이 | **4.24 고정, 저장소 미포함.** `tools/install_godotsteam.sh`로 설치([Steam 켜기](STEAM.md#steam-켜기)). 실제 Steam 서버·서명 빌드 검증은 게임별로 진행 |
| Steamworks SDK / `steamcmd` | Steam API 연동 및 Depot 업로드 | 파트너 계정·대상 OS 확정 후 설치 |
| itch.io `butler` | itch.io 빌드 업로드·패치 | 런타임 의존성 없음, 배포 PC에만 설치 |
| Apple `codesign` / `notarytool` | macOS Developer ID 서명·공증 | 공개 배포 시 Apple 개발자 계정으로 구성 |
| Windows `SignTool` | Windows Authenticode 서명 | 공개 배포 시 코드 서명 인증서로 구성 |

실제 대상 OS에서 확인하지 않은 SDK는 채택 BOM에 넣지 않으며, 개발용 Mock 통과가 실제 플랫폼 SDK 호환성을 보증하지는 않는다.

## 새 의존성을 추가할 때

외부 플러그인이나 라이브러리를 도입할 때는 `README.md`의 BOM 표와 이 문서에 **이름, 정확한 버전, 릴리스 URL·커밋 해시, 라이선스, 네이티브 SDK 버전, 지원 아키텍처, Godot 4.7.2 호환성 근거, 설치 방법, 검증 일자**를 함께 기록한다.

실제 대상 OS에서 export 및 기능 동작까지 확인한 조합만 검증 완료(Verified)로 표기하며, 서명 키·인증서·토큰은 Git에 포함하지 않는다.
