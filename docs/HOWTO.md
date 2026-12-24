# 자주 하는 작업

게임 제작 중 자주 다루는 작업을 단계별로 정리했다. 모든 경로는 저장소 루트 기준이며, 주요 개념은 [개발 안내](DEVELOPMENT.md#용어)에서 확인할 수 있다.

- [첫 장면 바꾸기](#첫-장면-바꾸기)
- [입력 액션 추가하기](#입력-액션-추가하기)
- [일시 정지 메뉴와 종료 처리](#일시-정지-메뉴와-종료-처리)
- [진행 저장과 세이브 구조 변경](#진행-저장과-세이브-구조-변경)
- [사용자 설정 항목 추가하기](#사용자-설정-항목-추가하기)
- [사운드 재생하기](#사운드-재생하기)
- [장면 전환하기](#장면-전환하기)
- [UI 테마 바꾸기](#ui-테마-바꾸기)
- [다국어 번역 추가하기](#다국어-번역-추가하기)
- [앱 아이콘 바꾸기](#앱-아이콘-바꾸기)
- [Steam 업적·리더보드 연동하기](#steam-업적리더보드-연동하기)

## 첫 장면 바꾸기

1. 일시 정지 메뉴와 창 닫기 확인이 미리 연결된 `game/main.tscn`을 연다.
2. 루트 노드 타입은 게임에 맞게(`Node2D`, `Node3D` 등) 변경해도 되며, `game/main.gd`의 두 줄(`PauseMenu` 추가, `quit_requested` 연결)만 유지한다.
3. `config/game.cfg`에서 `main_scene="res://game/main.tscn"`으로 설정하고 **F5**로 실행한다.

예제 폴더(`examples/`)는 기본 설정(`[export] exclude_demo=true`)으로 빌드에서 빠지며, 필요 없으면 폴더째 지워도 된다.

## 입력 액션 추가하기

이동(`move_*`), 기본 행동(`primary_action`), 일시 정지(`pause`), 전체 화면(`toggle_fullscreen`) 액션은 기본 등록되어 있다. 점프·상호작용 같은 게임 전용 액션을 추가하려면:

1. **Project → Project Settings → Input Map**에서 새 액션(예: `interact`)과 기본 키·버튼을 추가한다.
2. 플레이어가 설정창에서 키를 바꿀 수 있도록 `game/game_init.gd`에 등록한다.

```gdscript
var error := InputManager.register_action(&"interact")
if error != OK:
	return {"error": error}
```

Input Map에 미리 넣지 않고 코드로 기본 입력을 함께 지정할 수도 있다.

```gdscript
InputManager.register_action(&"interact", [DefaultInput.key(KEY_E), DefaultInput.button(JOY_BUTTON_X)])
```

3. 게임 스크립트에서 입력을 읽는다.

```gdscript
if Input.is_action_just_pressed("interact"):
	open_door()
var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
```

등록된 액션은 `SettingsPanel` 목록에 자동 표시된다. 키보드·마우스와 게임패드 각각 주 입력·보조 입력 두 슬롯을 바꿀 수 있고 보조 슬롯은 비울 수도 있으며(`InputManager.clear_slot()`), 변경 내역은 `user://input.cfg`에 저장된다.

## 일시 정지 메뉴와 종료 처리

`game/main.tscn`에는 기본 연결되어 있으며, 다른 장면에 직접 붙일 때는 아래와 같이 작성한다.

```gdscript
func _ready() -> void:
	add_child(PauseMenu.new())                    # Esc / 패드 Start로 열기·닫기
	App.quit_requested.connect(_on_quit_requested) # 창 닫기(X) 요청 처리

func _on_quit_requested() -> void:
	App.dialogs.confirm_quit()                    # 저장 후 종료 확인창 표시
```

- **이유별 일시 정지**: 컷신 등 게임 내 일시 정지는 `App.set_paused("cutscene", true/false)`처럼 이름별로 켜고 끈다. 활성화된 이유가 모두 해제되어야 게임이 재개된다.
- **일시 정지 중 동작 유지**: 일시 정지 상태에서도 입력·애니메이션을 처리해야 하는 노드는 `process_mode = Node.PROCESS_MODE_ALWAYS`로 설정한다.
- **저장 실패 처리**: 종료 저장이 실패하면 `App.dialogs`가 머무르기·재시도·저장 없이 종료 대화상자를 띄운다(`App.quit_failed` 시그널을 직접 구독하면 기본 대화상자 대신 커스텀 UI로 처리 가능).
- **커스텀 일시 정지 메뉴**: 기본 단축키 처리를 끄려면 `PauseMenu`의 `handle_pause_action = false`로 두고 `open()` / `close()`를 호출하거나, `App.set_paused("menu", ...)`를 직접 제어한다.

## 진행 저장과 세이브 구조 변경

```gdscript
SaveManager.set_value("progress", {"stage": 5, "coins": 120})
var error := SaveManager.flush()   # 즉시 저장 (생략해도 30초 주기·일시 정지·종료 시 자동 저장)
if error != OK:
	show_save_error(error)          # 게임 UI 오류 안내

var progress: Dictionary = SaveManager.data.get("progress", {})
var stage := int(progress.get("stage", 1))   # JSON 숫자는 float로 역직렬화될 수 있으므로 int 변환 권장
```

- `SaveManager.data` 내부 딕셔너리를 직접 수정했다면 `SaveManager.mark_dirty()`를 호출해 변경 사실을 알린다.
- JSON 호환 타입(`Dictionary`, `Array`, 문자열, 숫자, `bool`)만 저장한다.

출시 후 세이브 데이터 구조를 바꿀 때는 `game/game_init.gd`에서 스키마 버전을 올리고 마이그레이션 함수를 등록한다.

```gdscript
SaveManager.schema_version = 2
SaveManager.register_migration(1, func(old: Dictionary) -> Dictionary:
	old["difficulty"] = "normal"
	return old)
```

기존 마이그레이션에서 `return {}`로 진행 데이터를 비웠다면 `old.clear()` 후 `return old`를 반환하도록 수정한다([마이그레이션 반환 규칙](ARCHITECTURE.md#저장-데이터와-설정) 참고).

세이브 파일이 손상되었거나 현재 빌드보다 상위 버전이면 원본 보호를 위해 덮어쓰기가 차단된다(`SaveManager.write_blocked`). 플레이어에게 초기화 동의를 받은 뒤에만 `SaveManager.reset_slot()` → `flush()`를 호출한다.

## 사용자 설정 항목 추가하기

음량·화면 외에 게임 고유 환경 설정도 `user://settings.cfg`에 함께 저장할 수 있다.

```gdscript
var error := Settings.set_setting("subtitles_enabled", true)   # 저장 실패 시 메모리 값도 유지됨
var subtitles: bool = Settings.get_setting("subtitles_enabled", false)
Settings.changed.connect(func(key: String, value: Variant): ...)
```

스테이지·재화 같은 플레이 진행 데이터는 `Settings`가 아니라 `SaveManager`에 저장한다.

## 사운드 재생하기

```gdscript
AudioManager.play_bgm(preload("res://game/audio/theme.ogg"))   # 동일 곡 재생 중이면 유지 (처음부터 재생은 두 번째 인자 true)
AudioManager.play_sfx(preload("res://game/audio/hit.wav"))
AudioManager.play_ui(preload("res://game/audio/click.wav"))
```

장면에 직접 배치한 `AudioStreamPlayer2D` / `3D`는 Inspector의 **Bus** 속성을 `SFX`, `BGM`, `UI` 중에서 선택한다. 버스 레이아웃은 `default_bus_layout.tres`에 정의되어 있으며 설정창 음량 슬라이더와 자동 연동된다.

## 장면 전환하기

```gdscript
var error := SceneManager.change_scene("res://game/scenes/stage_2.tscn")
SceneManager.transition_completed.connect(on_stage_ready)
SceneManager.transition_failed.connect(on_transition_failed)
```

`change_scene()`의 `OK` 반환은 전환 요청 접수만 뜻하며, 실제 전환 완료는 `transition_completed` 시그널로 확인한다(전환 중 중복 요청은 `ERR_BUSY` 반환, 로딩 화면은 `ui/loading/loading.tscn`).

## UI 테마 바꾸기

프로젝트 기본 테마는 `ui/theme/default_theme.tres`(`gui/theme/custom`)다. 테마 편집기에서 버튼·패널 스타일과 글꼴을 수정하면 일시 정지 메뉴·설정창·대화상자에 일괄 반영된다. 게임 전용 테마를 새로 만들려면 `game/` 아래에 저장한 뒤 `gui/theme/custom` 경로를 변경한다.

## 다국어 번역 추가하기

1. 첫 줄에 `keys`와 언어 코드를 적은 `game/i18n/text.csv`를 작성한다.

```csv
keys,en,ko
MENU_START,Start,시작
```

2. Godot 에디터가 CSV를 임포트하며 생성한 `text.en.translation`, `text.ko.translation`을 **Project Settings → Localization → Translations**에 등록한다.
3. 스크립트에서는 `tr("MENU_START")`를 호출하고, 장면의 `Label`·`Button`에는 텍스트 값에 키(`MENU_START`)를 그대로 입력한다.
4. 언어 변경은 `Settings.set_setting("language", "ko")`로 처리하며 다음 실행에도 유지된다. 첫 실행 시에는 `OS.get_locale()`과 가장 잘 맞는 등록 언어를 고르고, 일치 항목이 없으면 프로젝트 fallback 로케일을 사용한다.

공통 UI 문구는 `ui/i18n/ui.csv`에 영어·한국어가 기본 내장되어 있으며, 설정창의 **Language** 목록은 등록된 번역 리소스에서 자동 생성된다.

- 공통 UI 문구 수정은 `ui/i18n/ui.csv`의 해당 셀을 편집한다.
- 새 언어(예: `ja`)를 추가할 때는 `ui/i18n/ui.csv`와 게임 CSV 양쪽에 열을 추가하고, 생성된 `ui.ja.translation`도 Translations에 등록한다(언어 선택창 표시 이름은 `UI_LANGUAGE_NAME` 행에 기재).
- 게임 입력 액션 이름은 CSV에 `UI_ACTION_<대문자_액션명>` 키(예: `UI_ACTION_INTERACT`)를 넣으면 설정창에서 번역되며, 키가 없으면 `Interact` 형태로 자동 표시된다(물리 키·버튼 이름은 엔진 제공 문자열을 그대로 사용).

기본 테마에는 별도 한글 폰트가 포함되어 있지 않아 OS 대체 글꼴로 렌더링된다. 한글 글꼴이 없는 환경을 대비해 출시 전 라이선스가 확인된 한글 포함 폰트를 테마 기본 글꼴로 지정하는 것을 권장한다.

## 앱 아이콘 바꾸기

- **창·작업 표시줄 아이콘**: 루트의 `icon.svg`를 교체한다(`application/config/icon`).
- **Windows `.exe` 아이콘**: 다중 해상도(16~256px) `.ico` 파일을 만들어 Windows 프리셋의 **Application → Icon** 및 `application/config/windows_native_icon`에 지정한다.
- **macOS 앱 아이콘**: `.icns` 파일을 macOS 프리셋의 **Application → Icon** 및 `application/config/macos_native_icon`에 지정한다.

`configure.gd`는 프리셋에 설정된 아이콘 경로를 덮어쓰지 않는다([Godot 아이콘 설정 가이드](https://docs.godotengine.org/en/stable/tutorials/export/changing_application_icon_for_windows.html) 참고).

## Steam 업적·리더보드 연동하기

게임 코드에서는 SDK를 직접 호출하지 않고 항상 `App.store`를 사용한다(실제 SDK 연결은 [Steam 안내](STEAM.md) 참고).

```gdscript
if App.store.supports("achievements"):
	App.store.unlock_achievement("FIRST_WIN")   # config/game.cfg [store]에 정의한 논리 ID
App.store.request_failed.connect(on_store_failed)
```

스토어 업적 달성 여부에 의존해 게임 내 보상이나 진행도를 지급하지 말고, 모든 게임 상태는 `SaveManager`에 기록한다.
