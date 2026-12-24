# 템플릿 적용 절차

이 템플릿으로 새 게임을 시작하거나, 기존 프로젝트에 이식하거나, 상위 템플릿 버전을 반영할 때 따르는 안내서다. 게임 고유 설계·검증 문서는 `docs/game/`에 작성하고, `docs/template/` 폴더는 템플릿 출처 및 변경 기록용으로 유지한다.

템플릿 저장소: <https://github.com/harpuria/godot-pc-template>

## 1. 새 게임 시작하기

GitHub 저장소 페이지에서 **Use this template → Create a new repository**를 선택하면 템플릿의 과거 커밋 이력 없이 깨끗한 새 저장소가 생성된다. 생성한 저장소를 클론한 뒤 [3. 게임 설정](#3-게임-설정)으로 이동한다.

GitHub 웹 기능을 쓰지 않고 수동으로 시작할 때는 클론 후 `.git` 이력을 새로 초기화한다.

```bash
git clone https://github.com/harpuria/godot-pc-template.git my-game
cd my-game
git rev-parse HEAD        # 출처 기록용 커밋 해시 메모
rm -rf .git
git init
```

## 2. 기존 게임에 이식하기

템플릿을 임시 경로에 클론한 뒤, 기존 게임 파일을 덮어쓰지 않도록 복사하고 충돌하는 설정 파일만 수동 병합한다(기존 `.git` 이력, 원격 저장소, 게임 코드는 그대로 보존).

```bash
git clone https://github.com/harpuria/godot-pc-template.git /tmp/godot-pc-template
rsync -a --ignore-existing --exclude .git --exclude .godot --exclude build --exclude dist \
  /tmp/godot-pc-template/ /path/to/existing-game/
```

| 파일 / 경로 | 병합 및 유지 기준 |
| --- | --- |
| `autoload/`, `core/`, `services/`, `tools/` | 공통 프레임워크로 그대로 유지 |
| `.codex/config.toml`, `.mcp.json` | 새 게임은 프로젝트 단위 Godot AI 연결을 그대로 사용한다. 기존 게임은 쓰던 MCP 설정을 보존하고 필요한 항목만 병합한다([연결·교체 안내](../DEVELOPMENT.md#godot-mcp) 참고) |
| `addons/godot_ai/` | 기본 활성화된 에디터 MCP 플러그인(export 제외). 업그레이드 시 폴더를 직접 덮어쓰지 말고 에디터 **Godot AI** 독의 **Update**를 실행한 뒤 `.codex/config.toml`·`.mcp.json` 버전 정보도 함께 맞춘다 |
| `ui/` (`menus`, `dialogs`, `settings`, `loading`, `theme`, `i18n`) | 공통 UI로 유지하되 테마(`default_theme.tres`)와 `ui/i18n/ui.csv` 문구·언어 열은 게임에 맞게 수정 가능 |
| `scenes/bootstrap.*` | 프로젝트 시작 진입점으로 유지(게임 초기화 로직은 초기화 훅에 작성) |
| `examples/` | 공통 기능 예제. 게임과 공통 테스트가 쓰지 않으므로 지워도 된다(남겨 두면 `exclude_demo=true` 기본값으로 export에서 제외) |
| `tests/`, `tools/validate.sh` | 프레임워크 회귀 테스트로 유지(게임 전용 테스트는 별도 작성) |
| `game/` | 새 게임은 기본 골격(`main.tscn`, `game_init.gd`)에서 시작하고, 기존 게임은 원래 파일을 유지 |
| `project.godot`, `export_presets.cfg`, `default_bus_layout.tres` | 기존 게임의 Autoload·입력·렌더러·테마·프리셋·오디오 버스와 수동 병합 |
| `config/game.cfg` | 게임 고유 메타데이터 및 옵션으로 수정 |
| `AGENTS.md` / `CLAUDE.md` | 공통 작업 규칙을 프로젝트 지침에 병합(`CLAUDE.md`의 `@AGENTS.md` 참조 유지) |
| `README.md` | 게임 소개 문서로 개편 가능(단, Dependency BOM과 주요 문서 링크는 유지) |
| `docs/game/` | 게임 기획·출처·검증 기록. 새 게임은 양식을 채우고, 업데이트할 때 덮어쓰지 않는다 |
| `docs/*.md`, `docs/distribution/` | 프레임워크 레퍼런스 및 SteamPipe 예시로 유지 |
| `docs/template/` | 템플릿 출처·변경·검증 기록으로 유지 |
| `third_party/`, `.github/`, `.gitignore`, `.gitattributes`, `.editorconfig`, `.godot-version` | 라이선스 고지·CI·Git 제외 규칙·고정 엔진 버전 기준으로 유지 |

파일 복사만으로 기존 게임 코드가 자동 마이그레이션되지는 않는다. 일부 모듈만 선택 도입할 때는 초기화 순서와 API 계약을 직접 맞추고 적용 범위를 문서에 남긴다.

## 3. 게임 설정

1. `config/game.cfg`의 `[app]` 섹션에서 게임 이름, 숫자 버전, 고정 세이브 경로(`data_directory`), 실행 파일명(`executable_name`), 고유 `macos_bundle`을 입력하고 `main_scene="res://game/main.tscn"`으로 지정한다.
2. 세이브 스키마·마이그레이션과 게임 전용 입력 액션은 `game/game_init.gd`에 등록한다([자주 하는 작업](../HOWTO.md) 참고).
3. 스토어 연동은 기본으로 꺼져 있다(`store_enabled=false`, `mode="disabled"`). 업적·리더보드를 쓰면 `store_enabled=true`와 `[store]` ID 매핑을 채우고, 개발 중에는 `mode="mock"`(Debug 전용), 실제 Steam 연동 시에는 검증된 Adapter와 `mode="native"`를 설정한다([Steam 연결 안내](../STEAM.md) 참고).
4. `[export] exclude_demo=true`(기본값)를 유지하고, 런타임에 읽는 외부 JSON·CSV 파일은 `extra_include_filter`에 추가한다.
5. 리소스 임포트 후 `configure.gd`를 실행하고, `git diff`로 게임의 커스텀 Input Map 및 서명·SDK 프리셋 옵션이 보존되었는지 확인한다.

```bash
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tools/configure.gd
```

## 4. 출처 기록

[게임 문서](../game/README.md)의 **출처** 표에 템플릿 저장소, 버전·태그, 커밋 해시(`git rev-parse HEAD` 결과), 적용 날짜를 기록한다. 제외하거나 수정한 프레임워크 파일이 있다면 같은 표에 적는다.

## 5. 검증

[변경 후 검증](../CODEBASE_MAP.md#변경-후-검증) 스크립트를 실행한 뒤 에디터에서 **F5**로 첫 장면 진입과 초기화 훅 동작을 확인한다. 공통 회귀 테스트는 `init_script` 통과 여부를 확인한 뒤 독립된 테스트 기준값으로 프레임워크 계약을 검증하므로, `config/game.cfg`와 `game/game_init.gd`를 게임용으로 바꾸거나 `examples/`를 지워도 그대로 통과한다(게임 고유 규칙 테스트는 별도 추가).

Windows·macOS 실기기 빌드, 서명·공증, 스토어 연동 결과는 파생 게임의 [게임 문서](../game/README.md)에 직접 기록하며, 템플릿의 검증 기록으로 대체하지 않는다.

## 템플릿 버전 업데이트

1. 현재 적용 버전과 목표 버전 사이의 [변경 기록](CHANGELOG.md)에서 브레이킹 체인지 및 `"기존 게임 적용"` 안내를 확인한다.
2. 템플릿 저장소에서 두 버전의 공통 프레임워크 변경분만 비교한다(`git diff <old> <new> -- addons/godot_ai autoload core services ui tools scenes tests`).
3. 게임의 `game/`, `docs/game/`, `config/game.cfg` 설정값, 사용자 데이터 호환성, 게임 문서를 보존하면서 프레임워크 변경 사항을 병합한다(`config/game.cfg`에는 신규 키만 추가).
4. `configure.gd`와 공통·게임 회귀 검증을 다시 실행한다.
5. [게임 문서](../game/README.md)의 출처 표에서 템플릿 버전·태그·커밋 해시·적용 일자를 갱신한다. 예전 버전에서 `AGENTS.md`에 적어 둔 출처가 있으면 이 표로 옮긴다.
