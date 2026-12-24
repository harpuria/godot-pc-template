# 게임 폴더 (`game/`)

게임 전용 장면, 스크립트, 에셋, 세이브 스키마를 두는 폴더다. 템플릿을 업데이트해도 이 폴더의 파일은 덮어쓰지 않는다.

## 기본 제공 파일

| 파일 | 역할 |
| --- | --- |
| `main.tscn`, `main.gd` | 첫 장면 골격. 일시 정지 메뉴(`Esc` / 패드 `Start`)와 창 닫기 확인이 연결되어 있다. `config/game.cfg`의 `main_scene`에 지정한다 |
| `game_init.gd` | 초기화 훅(hook). 세이브 파일을 읽기 전에 한 번 실행되며 `config/game.cfg`의 `init_script`에 기본 연결되어 있다 |

## 폴더 구성

게임이 커져도 같은 자리에서 찾을 수 있도록 아래 구성을 기본으로 한다.

| 위치 | 내용 |
| --- | --- |
| `game/<기능>/` | 기능 단위 장면과 스크립트(예: `game/player/`, `game/enemies/`, `game/ui/`) |
| `game/data/` | 속도·비용·시간·확률 같은 조정 값. `Resource`(`.tres`)를 권장하며, JSON을 쓰면 `config/game.cfg`의 `extra_include_filter`에 `game/data/*.json`을 넣고 `tools/configure.gd`를 다시 실행한다 |
| `game/audio/`, `game/art/` | 게임 음원과 그림 |
| `tests/game/` | 게임 규칙 테스트(아래 참고) |

- 파일 이름은 `snake_case`, `class_name`은 `PascalCase`로 짓는다.
- 조정 값은 스크립트에 흩어 쓰지 않고 `game/data/` 또는 `config/game.cfg`에 둔다.

## 게임 규칙 테스트

`tests/game/`의 `.gd` 파일은 `tools/validate.sh`의 `game-tests` 검사로 자동 실행된다. 각 파일은 `GameTest`를 상속하고 `run(tree)`에서 `check(조건, 실패 메시지)`를 부른다. 실행 전에 초기화 훅과 `App.initialize()`가 끝나 있고 저장 경로는 임시 폴더로 분리된다.

```gdscript
extends GameTest

func run(_tree: SceneTree) -> void:
	check(2 + 2 == 4, "예시 규칙이 맞지 않는다")
```

템플릿에는 설정된 첫 장면을 불러올 수 있는지 확인하는 `tests/game/main_scene_test.gd`가 들어 있다.

## 초기화 훅 작성 규칙

세이브 스키마 버전·마이그레이션 함수, 설정창에서 바꿀 게임 입력 액션, 검증된 스토어 Adapter는 `game_init.gd`에서 등록한다.

- `RefCounted`를 상속하고 인수 없는 `before_app_initialize() -> Dictionary` 메서드를 정의한다.
- 성공 시 `{"error": OK}`, 실패 시 `{"error": ERR_...}`를 반환한다. 내부 호출에서 발생한 오류 코드도 그대로 반환해야 한다.
- `await`는 사용할 수 없다. 실패하거나 런타임 오류가 발생하면 게임 진입을 막고 화면에 오류 안내를 띄운다.

세부 계약은 [구조와 계약](../docs/ARCHITECTURE.md#초기화와-수명)을 참고한다.

## 공통 기능 사용하기

입력 추가, 일시 정지·종료, 저장, 설정, 오디오, 장면 전환, 번역 예제는 [자주 하는 작업](../docs/HOWTO.md)에 정리되어 있다. 스토어 기능은 네이티브 SDK를 직접 호출하지 않고 항상 `App.store`를 통해 호출한다.
