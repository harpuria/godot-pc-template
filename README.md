# godot-pc-template

Project: godot-pc-template  
Godot: **4.7.2 Standard**  
Language: GDScript  
Targets: Windows / macOS (Linux는 preset을 직접 추가)  
Distribution: Steam / itch.io / 단독 배포  
Template Version: **0.2.0**

Godot 기반 PC 게임 제작을 바로 시작할 수 있는 공통 템플릿이다. 세이브, 환경 설정, 오디오, 장면 전환, 화면 옵션, 입력 재설정, 일시 정지 메뉴, 종료 확인 기능이 기본 구성되어 있으며, 실제 게임은 `game/` 폴더에 작성한다.

기본 렌더러는 Compatibility로 2D·3D 게임 모두 바로 시작할 수 있다. 실제 검증 범위는 [검증 기록](docs/template/VALIDATION.md)을 참고한다.

## 1. 먼저 실행하기

1. [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) **Standard**를 설치한다.
2. Godot 실행 후 **Import**를 눌러 이 폴더의 `project.godot`를 연다.
3. **F5**를 눌러 빈 첫 장면(`game/main.tscn`)이 뜨고 `Esc`로 일시 정지 메뉴가 열리면 준비 완료다. 공통 기능 예제는 아래 [공통 기능 둘러보기](#2-공통-기능-둘러보기)에서 따로 실행한다.

### AI 클라이언트 연결 및 교체

에디터에는 **Godot AI 4.6.2**([업스트림](https://github.com/hi-godot/godot-ai)) MCP 플러그인이 기본 활성화되어 있다. 게임 실행 자체에는 MCP나 별도 Steam 클라이언트가 필요 없다.

두 설정 파일은 MCP 서버의 익명 사용 통계(telemetry)를 끈 채 실행한다(`--disable-telemetry`, `GODOT_AI_DISABLE_TELEMETRY=1`). 서버를 AI 클라이언트가 아니라 에디터의 **Godot AI** 독에서 직접 시작할 때는 독 설정에서 telemetry를 한 번 꺼 둔다(사용자별 에디터 설정이라 저장소에 남지 않는다).

1. AI 클라이언트와 Godot 양쪽에서 `uvx`를 실행할 수 있도록 **uv 0.9.25 이상**을 설치한다([설치 안내](https://docs.astral.sh/uv/getting-started/installation/)). 첫 연결 시 플러그인과 같은 버전의 서버를 PyPI에서 내려받는다.
2. Godot 에디터에서 프로젝트를 연 상태로, **같은 프로젝트 루트**에서 Codex 또는 Claude Code를 실행한다. Codex는 프로젝트 신뢰 후 `.codex/config.toml`을, Claude Code는 프로젝트 MCP 승인 후 `.mcp.json`을 읽으며 두 파일에 기본 stdio 연결 설정이 들어 있다(다른 클라이언트는 **Godot AI → Configure**에서 연결).
3. 클라이언트에서 `session_manage`(`list`)를 호출해 프로젝트 경로를 확인한다. 기본 포트는 HTTP `8000`, WebSocket `9500`이며, 포트를 바꾸면 두 설정 파일의 `--port`·`--ws-port`도 함께 맞춘다. 플러그인 업데이트 후에는 두 설정 파일의 `--from` 패키지 버전, `--exclude-newer` 시각, `--python` 범위를 새 [`plugin.cfg`](addons/godot_ai/plugin.cfg) 값에 맞춘다.
4. **다른 MCP로 교체할 때**: **Project → Project Settings → Plugins**에서 Godot AI를 끄고, 클라이언트 설정 파일(`.mcp.json`, 팀 전체 적용 시 `.codex/config.toml`까지 모두)의 `godot-ai` 항목을 새 서버 설정으로 교체한다. 새 MCP가 요구하는 에디터 플러그인을 켜고 클라이언트를 재시작하며, 이전에 독에서 전역 등록한 내역이 있다면 해당 클라이언트에서 함께 제거한다.

## 2. 공통 기능 둘러보기

공통 기능 예제는 `examples/demo/demo.tscn`이다. 에디터에서 이 장면을 연 뒤 **F6**(macOS는 `Cmd+R`, 현재 장면 실행)으로 띄운다. 게임 첫 장면과 공통 회귀 테스트는 `examples/`를 쓰지 않으므로 필요 없으면 폴더째 지워도 되고, 남겨 두어도 export에서는 자동으로 빠진다(`[export] exclude_demo=true`).

예제 화면 오른쪽 설정 패널과 아래쪽 버튼은 스크롤하면 모두 볼 수 있다. **Mock**은 Steam 계정이나 서버 없이 업적·리더보드 요청을 시험하는 개발용 가상 구현이다.

| 기능 | 조작 | 동작 결과 |
| --- | --- | --- |
| 진행 저장 | `Save test` → `Load test` | 저장한 `demo_count` 값을 다시 불러온다 |
| 세이브 폴더 열기 | `Open save folder` | 설치 폴더와 분리된 OS별 사용자 데이터 폴더가 열린다 |
| 오디오 재생 | `Play BGM`, `Play SFX`, `Play UI sound` | 버스별 사운드 재생 및 우측 슬라이더 음량 조절 |
| 화면 옵션 변경 | 모드·크기·VSync·FPS 선택 → `Preview display settings` | `Keep settings`로 확정하며, 15초 내 미확인 시 자동 복원된다 |
| 전체 화면 단축키 | `F11` 또는 `Alt+Enter` | 창 ↔ 테두리 없는 전체 화면을 확인창 없이 즉시 전환·저장한다 |
| 언어 변경 | 설정의 `Language`(언어) 선택 | 공통 UI 문구가 English / 한국어로 즉시 전환된다(첫 실행 시 OS 언어 적용) |
| 입력 재설정 | 우측 Action 선택 → `Rebind primary` / `Rebind secondary` / 보조 비우기(`key/mouse` · `controller`) | 입력한 장치 종류의 해당 칸만 변경하거나 보조 칸을 비운다(`Esc`로 취소) |
| 입력 초기화 | `Restore default controls` | 모든 입력을 기본 바인딩으로 되돌린다 |
| 일시 정지 메뉴 | `Esc`, 패드 `Start` 또는 `Open pause menu` | 게임을 멈추고 계속하기·설정·종료 메뉴를 연다 |
| 종료 확인 | `Quit` 또는 창 닫기(X) | 저장 후 종료를 확인하며, 저장 실패 시 머무르기·재시도·저장 없이 종료를 선택한다 |
| 장면 전환 | `Scene transition` → `Back to demo` | 장면이 바뀌어도 세이브·설정·오디오 관리자가 유지된다 |
| 스토어 요청 연습 | `Unlock demo achievement`, `Submit demo score` | Debug 빌드에서 `mock=true` 응답을 확인한다(예제를 단독 실행할 때만 Mock을 켠다) |

기본 조작은 `WASD`/방향키/왼쪽 스틱 이동, `Space`/좌클릭/패드 `A` 기본 행동이며, 메뉴와 대화상자는 방향키·`Tab`·패드(D-pad/스틱, `A` 선택, `B` 취소)로 조작한다.

## 3. 내 게임 시작하기

1. [템플릿 적용 절차](docs/template/APPLYING.md)에 따라 새 게임 저장소를 생성한다.
2. [`config/game.cfg`](config/game.cfg)의 `[app]` 항목을 게임 정보에 맞게 수정한다(첫 장면은 기본으로 골격인 `game/main.tscn`을 가리킨다).

```ini
name="My First PC Game"
version="0.1.0"
data_directory="MyStudio/MyFirstPCGame"
executable_name="my-first-pc-game"
macos_bundle="com.mystudio.myfirstpcgame"
main_scene="res://game/main.tscn"
```

- `data_directory`: 사용자 세이브 폴더 경로다. 출시 후 바꾸면 기존 세이브를 찾지 못하므로 고정한다.
- `executable_name`: 영문·숫자·하이픈(`-`)·밑줄(`_`)만 사용한다.

3. 프로젝트 루트에서 아래 명령을 실행해 프로젝트 설정과 export 프리셋을 갱신한다(`godot`가 `PATH`에 없는 macOS에서는 `/Applications/Godot.app/Contents/MacOS/Godot` 사용).

```bash
godot --headless --path . --script res://tools/configure.gd
```

4. 프로젝트를 다시 열고 **F5**를 눌러 `game/main.tscn` 진입과 `Esc` 일시 정지 메뉴 동작을 확인한 뒤 게임을 제작한다.

입력 액션 추가, 세이브 스키마 변경, 다국어 번역, 아이콘 교체 등 단계별 가이드는 [자주 하는 작업](docs/HOWTO.md)에 정리되어 있다.

## 4. PC 실행 파일 만들기

**Editor → Manage Export Templates**에서 **4.7.2** export templates를 설치하면 **Project → Export**에서 아래 6개 프리셋을 바로 사용할 수 있다.

| 배포 방식 | Windows | macOS |
| --- | --- | --- |
| 단독 배포 (스토어 없음) | `Windows Standalone` | `macOS Standalone` |
| itch.io | `Windows Itch` | `macOS Itch` |
| Steam | `Windows Steam` | `macOS Steam` |

- **Windows**: `x86_64` 실행 파일과 `.pck`가 생성되며, 폴더 안의 파일을 함께 배포한다.
- **macOS**: Intel·Apple Silicon 공용 Universal `.app`이 담긴 `.zip`이 생성된다.
- Linux·Steam Deck 빌드가 필요하면 [배포 안내](docs/DISTRIBUTION.md#linux--steam-deck-선택)에 따라 preset을 직접 추가한다.
- 처음 export하기 전에 [3단계의 `configure.gd`](#3-내-게임-시작하기)를 한 번 실행해 `build/` 출력 폴더를 생성해야 한다.

**Steam 연동은 기본으로 꺼져 있다.** GodotSteam용 Adapter가 들어 있고, 플러그인은 `tools/install_godotsteam.sh`로 설치한 뒤 설정을 바꿔 켠다([Steam 켜기](docs/STEAM.md#steam-켜기)). 플러그인 없이 빌드한 Release도 로컬 게임으로 정상 동작한다. macOS 프리셋은 로컬 테스트용 ad-hoc 서명 상태이므로 공개 배포 전 서명·공증은 [배포 안내](docs/DISTRIBUTION.md)를 따른다.

## 문제 해결

| 증상 | 확인 사항 |
| --- | --- |
| 내 게임 대신 다른 장면이 뜸 | `config/game.cfg`의 `main_scene` 경로 및 장면 파일 저장 여부 확인 |
| 시작 시 `"The game could not start"` 표시 | `game/game_init.gd`가 `{"error": OK}`를 반환하는지, 콘솔의 `Game init script failed` 로그 확인 |
| 변경한 화면 설정이 원래대로 돌아감 | 미리보기 적용 후 15초 안에 `Keep settings`(유지)를 눌러야 저장됨 |
| 키 변경이 거부됨 | 다른 액션이나 같은 액션의 다른 슬롯에 이미 할당된 입력인지 확인(`Esc`는 캡처 취소 키) |
| 창 전환 후 게임이 멈춰 있음 | 창으로 돌아오면 포커스 일시 정지는 자동 해제되며, 메뉴 일시 정지는 `Esc`/패드 `Start`로 닫음 |
| Steam 기능이 `Unavailable`로 표시됨 | 플러그인 미설치·Steam 클라이언트 미실행·`store_enabled`/`mode` 설정 확인. 미연결 Release에서는 정상 동작([Steam 안내](docs/STEAM.md) 참고) |
| 저장 실패 또는 쓰기 차단 발생 | 손상되었거나 상위 버전인 기존 세이브 원본 보호 상태([저장 계약](docs/ARCHITECTURE.md#저장-데이터와-설정) 참고) |
| export 시 `"export path doesn't exist"` 오류 | `configure.gd`를 실행해 `build/` 하위 출력 폴더 생성 |
| 실행 파일 export 실패 | **4.7.2** export templates 설치 여부 및 [배포 안내](docs/DISTRIBUTION.md) 확인 |

## Dependency BOM

| 구성 요소 | 버전 / 상태 |
| --- | --- |
| Godot / 내장 GDScript | **4.7.2** 고정, MIT |
| PC 템플릿 | **0.2.0**, 자체 GDScript, [MIT](LICENSE) |
| Godot AI (에디터 MCP 애드온) | **4.6.2** ([`hi-godot/godot-ai` `v4.6.2`](https://github.com/hi-godot/godot-ai/releases/tag/v4.6.2)), 순수 GDScript(네이티브 SDK 없음), [MIT](addons/godot_ai/LICENSE); 기본 활성화·export 제외·서버 telemetry 끔 |
| 외부 런타임 애드온 / 네이티브 SDK | 없음. GodotSteam **4.24**(Steamworks SDK 1.65, MIT)는 선택 설치이며 저장소에 넣지 않음([Steam 켜기](docs/STEAM.md#steam-켜기)) |
| 스토어 서비스(`StoreService`) / Steam Adapter / Mock | 저장소 내장 구현; Steam Adapter는 설정으로 켤 때만 등록, Mock은 Debug 전용 |
| PC export templates | 엔진과 동일한 **4.7.2**를 빌드 환경에 설치 |
| 예제 WAV / SVG 아이콘 | 자체 제작 에셋, 외부 에셋 패키지 없음 |

세부 출처와 배포 시 라이선스 고지 방법은 [의존성과 라이선스](docs/DEPENDENCIES.md)를 참고한다.

## 문서 안내

게임 개발 가이드:

- [자주 하는 작업](docs/HOWTO.md): 입력 액션 추가, 일시 정지·종료, 세이브 마이그레이션, 번역, 아이콘 교체
- [개발 참고](docs/DEVELOPMENT.md): 요구 환경, 폴더 구조, 핵심 용어, `config/game.cfg` 설정 표
- [게임 폴더 안내](game/README.md) · [설계 설명](docs/ARCHITECTURE.md)
- [PC 배포 안내](docs/DISTRIBUTION.md) · [Steam 연결 안내](docs/STEAM.md)

템플릿 관리 및 기록:

- [템플릿 적용 절차](docs/template/APPLYING.md) · [변경 기록](docs/template/CHANGELOG.md) · [검증 기록](docs/template/VALIDATION.md) · [구현 기록](docs/template/IMPLEMENTATION_PLAN.md)
- [코드 안내서](docs/CODEBASE_MAP.md) · [AI 작업 규칙](AGENTS.md)
