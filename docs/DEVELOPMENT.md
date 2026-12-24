# 개발 안내

첫 실행은 [README](../README.md), 기능별 구현 가이드는 [자주 하는 작업](HOWTO.md)을 참고한다. 이 문서는 요구 환경, 디렉터리 구조, Godot MCP 연결, 핵심 용어, `config/game.cfg` 설정 키를 빠르게 찾아보는 레퍼런스다(모든 경로·명령은 저장소 루트 기준).

## 요구 환경

- **Godot 4.7.2 Standard**(내장 GDScript, 검증 빌드: `4.7.2.stable.official.ed1daf0bf`).
- 실행 파일 export 시 동일 버전인 **4.7.2** export templates 필요.
- 외부 런타임 애드온, C#/.NET, Steam SDK 없이 에디터와 데모가 바로 실행된다. 기본 활성화된 **Godot AI**(`addons/godot_ai`, `v4.6.2`)로 외부 AI(MCP) 클라이언트를 연결할 때만 호스트에 [uv](https://docs.astral.sh/uv/)가 필요하다(`uv` 미설치 환경에서도 에디터·회귀 검사·export는 정상 동작).
- 터미널 명령의 `godot`는 `PATH`에 등록된 실행 파일을 뜻한다(macOS 기본 경로: `/Applications/Godot.app/Contents/MacOS/Godot`).

## 폴더 구조

```text
addons/godot_ai/         기본 활성화된 Godot AI MCP 에디터 플러그인 (export 시 자동 제외)
autoload/                앱 수명 공통 매니저 8종 (GameConfig, Settings, SaveManager, AudioManager,
                         WindowManager, InputManager, SceneManager, App)
core/                    입력 기본값, OS·데이터 경로 검증, JSON 원자적 저장, Debug 로거
services/store/          스토어 서비스(StoreService), 기본 Adapter 계약, Debug 전용 Mock
ui/menus/                재사용 일시 정지 메뉴 (PauseMenu)
ui/dialogs/              종료 확인 및 저장 실패 대화상자 (QuitDialogs, App.dialogs)
ui/settings/             재사용 화면·음량·언어·입력 설정 패널 (SettingsPanel)
ui/loading/              장면 전환 로딩 화면
ui/theme/                프로젝트 기본 UI Theme
ui/i18n/                 공통 UI 다국어 번역 (ui.csv: en, ko)
game/                    게임 전용 코드·리소스 (main.tscn 첫 장면 및 game_init.gd 초기화 훅 골격)
scenes/                  bootstrap 진입점
config/game.cfg          공개 게임 메타데이터·런타임 설정
default_bus_layout.tres  Master / BGM / SFX / UI 오디오 버스 구성
tools/                   설정 동기화(configure.gd), 회귀 검증(validate.sh), 라이선스 고지 생성, 문서 링크·버전 표기 검사(check_docs.py)
tests/                   공통 통합 테스트, 실패 주입 픽스처, 게임 규칙 테스트(tests/game/)
third_party/             엔진·서드파티 라이선스 고지문
docs/                    개발·설계·배포 가이드
examples/demo/           공통 기능 예제 장면·음원 (게임·테스트와 무관, 지워도 됨, export 기본 제외)
docs/game/               게임 기획·결정·검증 기록 양식 (파생 게임이 채움)
docs/template/           템플릿 적용 절차·변경 이력·검증 기록
docs/distribution/       SteamPipe 업로드 VDF 예시
.github/workflows/       GitHub Actions CI (Linux headless·Xvfb GUI, macOS headless 회귀 및 산출물 일관성 검사)
build/                   로컬 빌드·검증 출력 폴더 (Git 제외)
```

## Godot MCP

에디터에는 **Godot AI 4.6.2**([업스트림](https://github.com/hi-godot/godot-ai)) MCP 플러그인이 기본 활성화되어 있다. 게임 실행 자체에는 MCP나 별도 Steam 클라이언트가 필요 없다.

클라이언트 설정 파일 두 개(`.codex/config.toml`, `.mcp.json`)는 MCP 서버의 익명 사용 통계(telemetry)를 끈 채 실행한다(`--disable-telemetry`, `GODOT_AI_DISABLE_TELEMETRY=1`). 서버를 AI 클라이언트가 아니라 에디터의 **Godot AI** 독에서 직접 시작할 때는 독 설정에서 telemetry를 한 번 꺼 둔다(사용자별 에디터 설정이라 저장소에 남지 않는다).

1. AI 클라이언트와 Godot 양쪽에서 `uvx`를 실행할 수 있도록 **uv 0.9.25 이상**을 설치한다([설치 안내](https://docs.astral.sh/uv/getting-started/installation/)). 첫 연결 시 플러그인과 같은 버전의 서버를 PyPI에서 내려받는다.
2. Godot 에디터에서 프로젝트를 연 상태로, **같은 프로젝트 루트**에서 Codex 또는 Claude Code를 실행한다. Codex는 프로젝트 신뢰 후 `.codex/config.toml`을, Claude Code는 프로젝트 MCP 승인 후 `.mcp.json`을 읽으며 두 파일에 기본 stdio 연결 설정이 들어 있다(다른 클라이언트는 **Godot AI → Configure**에서 연결).
3. 클라이언트에서 `session_manage`(`list`)를 호출해 프로젝트 경로를 확인한다. 기본 포트는 HTTP `8000`, WebSocket `9500`이며, 포트를 바꾸면 두 설정 파일의 `--port`·`--ws-port`도 함께 맞춘다. 플러그인 업데이트 후에는 두 설정 파일의 `--from` 패키지 버전, `--exclude-newer` 시각, `--python` 범위를 새 [`plugin.cfg`](../addons/godot_ai/plugin.cfg) 값에 맞춘다.
4. **다른 MCP로 교체할 때**: **Project → Project Settings → Plugins**에서 Godot AI를 끄고, 클라이언트 설정 파일(`.mcp.json`, 팀 전체 적용 시 `.codex/config.toml`까지 모두)의 `godot-ai` 항목을 새 서버 설정으로 교체한다. 새 MCP가 요구하는 에디터 플러그인을 켜고 클라이언트를 재시작하며, 이전에 독에서 전역 등록한 내역이 있다면 해당 클라이언트에서 함께 제거한다.

## 용어

| 용어 | 설명 |
| --- | --- |
| Autoload | 앱 시작 시 한 번 생성되어 장면 전환 후에도 유지되는 전역 싱글톤 노드(`SaveManager.flush()`처럼 이름으로 호출) |
| 초기화 훅 (init hook) | `game/game_init.gd`의 `before_app_initialize()`. 세이브 로드 전에 스키마·입력 액션·스토어 Adapter를 등록한다 |
| 배포 채널 | `standalone`(단독 배포) / `itch` / `steam`. export 프리셋의 feature 태그로 결정된다 |
| ESD / 스토어 서비스 | Steam 등 디지털 유통 플랫폼 기능. 게임 코드는 `App.store`(`StoreService`)만 호출한다 |
| Adapter | 외부 네이티브 SDK(예: GodotSteam)를 `StoreAdapter` 인터페이스에 맞춰 감싼 구현체 |
| Mock | 실제 SDK 없이 성공 응답을 시뮬레이션하는 개발용 Adapter(Debug 빌드 전용) |
| 일시 정지 이유 (pause reason) | `menu`, `focus`, `quit_dialog` 등 독립된 일시 정지 식별자. 모든 이유가 해제되어야 게임이 재개된다 |
| 화면 미리보기 | 변경한 화면 옵션을 먼저 적용하고 15초 내 확인 시에만 저장하는 안전장치(`F11` / `Alt+Enter` 단축키 전환은 즉시 저장) |
| 주 입력 / 보조 입력 | 각 액션마다 장치군(키보드·마우스 / 게임패드)별로 최대 2개까지 지정할 수 있는 입력 슬롯 |

## 설정 (`config/game.cfg`)

| 섹션 | 주요 키 | 반영 시점 |
| --- | --- | --- |
| `app` | `name`, `version`, `data_directory`, `executable_name`, `macos_bundle` | `configure.gd` 실행 후 에디터 재시작 |
| `app` | `main_scene`, `init_script` | 게임 재실행 |
| `display` | `viewport_*`, `window_*`, `minimum_*` 크기 | `configure.gd` 실행(사용자 저장 설정이 기본값보다 우선) |
| `display` | `default_mode`, `default_vsync`, `default_max_fps` | 신규 사용자의 초기 기본값 |
| `input` | `controller_deadzone` | `configure.gd` 실행 또는 재실행 (`0.05`~`0.95`) |
| `export` | `extra_include_filter`, `extra_exclude_filter`, `exclude_demo`, `steam_only_filter` | `configure.gd` 실행 후 export |
| `lifecycle` | `pause_on_focus_loss`, `mute_on_focus_loss` | 게임 재실행 |
| `save` | `autosave_seconds` | 게임 재실행 (최소 `1`초) |
| `features` | `store_enabled` | 게임 재실행 |
| `distribution` | `channel` | 에디터 테스트용 (export 빌드에서는 프리셋 채널이 우선) |
| `services` | `mode` (`mock` / `native` / `disabled`) | 게임 재실행 (Mock은 Debug 전용) |
| `store` | `achievement_ids`, `leaderboard_ids`, `timeout_seconds` | 게임 재실행 |

주의 사항:

- `app/version`은 숫자 `major.minor.patch[.build]` 형식의 게임 버전이며, 템플릿 버전(`GameConfig.TEMPLATE_VERSION`)과는 별개다.
- `data_directory`는 `.`이나 `..`을 포함하지 않는 상대 경로여야 하며, 출시 후 변경하면 기존 세이브 경로와 분리되므로 고정한다.
- `macos_bundle`은 게임 고유의 reverse-DNS 식별자로 변경한다.
- 인증서·비밀 키·계정 토큰은 이 파일에 넣지 않는다(스토어 App ID 등 공개 식별자만 기재).

`[app]`, `[display]`, `[export]` 값을 바꾼 뒤에는 아래 명령으로 프로젝트에 반영한다(새로 클론한 직후에는 `--import`를 먼저 실행).

```bash
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tools/configure.gd
```

`configure.gd` 동작 방식:

- 먼저 `app/main_scene`이 인스턴스화 가능한 `PackedScene`인지 검증하고 `build/` 하위 출력 폴더를 준비한다. 잘못된 장면 경로이거나 출력 폴더 생성에 실패하면 오류 경로를 알리고 `project.godot`·프리셋을 수정하기 전에 즉시 중단한다.
- 검증을 통과하면 앱 이름·저장 경로, 화면 크기, 기본 입력 액션(및 기존 기본 액션의 데드존), 공통 UI 번역 등록, export 프리셋 0~5번(Windows·macOS × Standalone·Itch·Steam)을 갱신한다.
- 게임에서 추가·수정한 Input Map 바인딩, 커스텀 feature 태그, 코드 서명·아이콘 등 기존 프리셋 옵션은 그대로 보존한다. 직접 추가하는 커스텀 프리셋은 9번 이후 슬롯에 두어야 하며, 0~8번 자리에 다른 이름의 프리셋이 있으면 덮어쓰지 않고 실패 처리한다.

## 사용자 데이터 파일

| 파일 경로 | 담당 매니저 | 저장 내용 |
| --- | --- | --- |
| `user://saves/slot_1.json` | `SaveManager` | 게임 진행 데이터 |
| `user://settings.cfg` | `Settings` | 음량·언어·화면 옵션 및 게임별 추가 환경 설정 |
| `user://input.cfg` | `InputManager` | 사용자 재설정 키·패드 바인딩 |

`user://`는 `data_directory` 기준 OS별 표준 사용자 폴더에 매핑된다(Windows `%APPDATA%\<data_directory>`, macOS `~/Library/Application Support/<data_directory>`, Linux `~/.local/share/<data_directory>`). 파일 손상 시 원본을 덮어쓰지 않고 보존하며, 상세 복구 규칙은 [구조와 계약](ARCHITECTURE.md#저장-데이터와-설정)을 참고한다.

## 화면 해상도와 스케일링

`window_size`는 창 모드 외곽 크기이며, 게임 내부 기준 해상도는 `display/viewport_*`를 따른다. 기본 스트레치 설정은 `canvas_items` + `expand`이므로 화면 비율에 따라 가시 영역이 확장된다. 카메라 제어, 3D 렌더러 전환, 픽셀 아트 정수 배율 스케일링 등은 게임 장르에 맞춰 조정한다.

## 검증 및 배포

코드 수정 후 회귀 검사는 [변경 후 검증](CODEBASE_MAP.md#변경-후-검증)을, 실행 파일 빌드·서명·스토어 업로드는 [PC 배포 안내](DISTRIBUTION.md)를 따른다. 템플릿 자체의 실제 확인 범위는 [검증 기록](template/VALIDATION.md)에 정리되어 있다.
