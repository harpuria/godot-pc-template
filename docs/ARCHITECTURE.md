# 구조와 계약

기준: PC 템플릿 **0.2.0**. `autoload/`, `core/`, `services/`, 공통 `ui/`를 수정하기 전에 읽는 설계 문서다. 일반 사용법은 [자주 하는 작업](HOWTO.md)을 참고한다.

## 레이어와 책임

```text
Game (game/)
  ├─ 공통 Autoload: SaveManager, Settings, AudioManager, WindowManager,
  │                InputManager, SceneManager, App
  ├─ 재사용 UI: PauseMenu, SettingsPanel, App.dialogs (QuitDialogs)
  └─ App.store (StoreService)
       └─ StoreAdapter / Debug Mock / SteamStoreAdapter(설정으로 켤 때) / 게임이 등록한 SDK Adapter
            └─ Steam 등 외부 Plugin / Native SDK
```

게임 규칙·보상·세이브 스키마는 `game/`이 소유하며, `App`은 초기화 순서와 앱 수명 주기만 관리한다. 디지털 스토어(ESD) 연동은 `StoreAdapter` 계층에서 캡슐화하므로 게임 코드에서 네이티브 싱글톤을 직접 호출하지 않는다. 단독 배포(`standalone`)와 `itch` 채널은 별도 SDK 없이 동작한다.

## 초기화와 수명

Autoload 생성 순서는 [코드 지도](CODEBASE_MAP.md)의 실행 흐름을 따른다. 진입 장면인 `bootstrap`은 `App.initialize()` 호출 전에 `app/init_script`(기본값 `game/game_init.gd`) 훅을 먼저 실행하며, 이 훅에서 세이브 스키마·마이그레이션, 재설정 대상 입력 액션, 검증된 스토어 Adapter를 등록한다.

초기화 훅 계약:

- `RefCounted`를 상속하고, 필수 인자 없는 생성자와 인자 없는 동기 메서드 `before_app_initialize() -> Dictionary`를 구현한다.
- 성공 시 `{"error": OK}`, 실패 시 `{"error": ERR_...}`를 반환한다.
- 메서드 시그니처 불일치, 반환값 누락, 명시적 오류 코드, 런타임 오류가 발생하면 `App` 초기화·세이브 로드·첫 장면 진입을 모두 차단하고 화면에 오류 안내를 띄운다(창 닫기는 허용).
- 반환 타입을 `int`/`Error` 대신 `Dictionary`로 설계한 이유는, GDScript 런타임 오류 시 기본 반환값 `0`이 `OK`와 같아 초기화 실패가 성공으로 둔갑하는 문제를 원천 차단하기 위함이다.

`App.initialize()`는 프로세스 수명 동안 한 번만 실행된다. `store_enabled=false`이면 스토어 초기화를 건너뛴다. Debug 빌드의 `mode="mock"`은 Mock Adapter를, `mode="native"`와 초기화 훅에 등록된 Adapter 조합은 실제 SDK 연결을 활성화한다(Steam 등 채널별 등록 여부는 훅에서 분기). 그 외 조건에서는 `available = false` 상태가 되며 로컬 게임 기능은 그대로 동작한다. Release 빌드에서는 어떤 경우에도 Mock을 선택하거나 초기화하지 않는다.

모든 공통 매니저는 앱 수명 동안 유지된다. `SceneManager`는 진행 중인 전환이 있을 때 중복 요청을 `ERR_BUSY`로 거절하며, 로딩 화면이 최소 두 프레임 렌더링된 뒤 메인 스레드에서 다음 장면을 로드한다. 첫 진입 장면이 지연 로드 단계에서 실패하면 `bootstrap`이 해당 장면 경로를 포함한 시작 실패 문구를 화면에 표시한다(대용량 리소스 백그라운드 스트리밍은 게임별 확장 영역).

## 저장 데이터와 설정

- **`SaveManager`**: `user://saves/slot_1.json`에 `{version, data}` 구조로 기록하며, 변경 감지(dirty) 자동 저장과 순차 마이그레이션을 지원한다(JSON 호환 데이터만 허용).
- **`Settings`**: `user://settings.cfg`에 음량·언어·화면 옵션과 게임별 추가 설정을 저장한다.
- **`InputManager`**: `user://input.cfg`에 입력 장치 구분과 정수형 키·버튼 코드만 기록하며, 임의의 Godot `Object` 역직렬화는 허용하지 않는다.
- **원자적 파일 교체(`JsonStore` 및 설정 파일)**: 디렉터리 생성 → 동일 폴더 내 `.tmp` 파일 기록 및 `flush` → 원본 경로로 `rename` 순으로 저장한다. Windows에서는 기존 파일이 있을 때 `rename` 전에 원본을 삭제해야 하므로, 원본이 유실되고 온전한 `.tmp`만 남아 있는 비정상 종료 흔적을 발견하면 `SaveManager`·`Settings`·`InputManager` 모두 `.tmp`를 원본으로 먼저 무손실 복구한 뒤 후속 작업(마이그레이션 등)을 진행한다. 반면 원본 없이 첫 저장 도중 끊긴 불완전 `.tmp`(빈 파일·깨진 구문)만 남은 경우에는 쓰기를 막지 않고 신규 사용자로 시작한다.

세이브 마이그레이션 계약 및 손상 파일 보호:

- 각 마이그레이션 함수는 다음 버전의 데이터를 `Dictionary`로 반환한다. 진행 데이터를 전부 비우려면 전달받은 딕셔너리 사본에 `clear()`를 호출한 뒤 **그 인스턴스를 그대로 반환**해야 한다. GDScript 런타임 오류 시에도 엔진이 새 빈 `{}` 인스턴스를 반환할 수 있으므로, 새로운 빈 `{}` 반환은 `ERR_INVALID_DATA`로 거부해 런타임 오류로 인한 데이터 유실을 막는다. 모든 단계가 성공했을 때만 메모리와 디스크를 갱신한다.
- 세이브 파일의 파싱·스키마·마이그레이션 실패나 미래 버전·소수점 버전 감지 시에는 메모리와 디스크 원본을 보존하고 이후 저장을 차단(`write_blocked`)한다. 차단은 정상 로드 성공 시 또는 사용자 확인을 거친 `reset_slot()` 호출 시에만 풀린다.
- `Settings`와 `InputManager` 역시 파일 손상이나 알려진 설정 키의 타입·범위 위반 시 원본과 메모리를 보존한 채 쓰기를 차단하며, `reset` 시 디스크 기록까지 성공해야만 차단 상태가 해제된다. `Settings.set_many()`도 디스크 기록 성공 후에만 메모리·로케일·`changed` 시그널을 반영한다.

한계 및 기본 정책:

- 임시 파일 교체는 쓰기 중단에 따른 파일 파손을 줄여 주지만, 다중 프로세스 동시 실행 잠금, 갑작스러운 전원 차단의 완벽 복구, 파일 암호화, 다중 슬롯 UI, 서버 동기화, 단일 OS 계정 내 다중 Steam 계정 분리는 기본 제공하지 않는다.
- 기본 자동 저장(30초 주기)은 `App.initialize()` 완료 후 시작되며, 일시 정지 진입 및 정상 종료 시에도 변경분을 즉시 `flush`한다.
- 세이브 폴더는 `app/data_directory`로 고정되며 게임 표시 이름(`app/name`)을 바꿔도 영향을 받지 않는다(Steam Cloud 충돌 처리 및 경로 매핑은 별도 설정 영역).

## 화면 설정과 입력

`WindowManager`는 창 모드(`windowed`), 테두리 없는 전체 화면(`borderless`), 독점 전체 화면(`exclusive_fullscreen`), 창 크기, VSync, 최대 FPS를 제어한다.

- **미리보기와 롤백**: 설정 패널을 통한 화면 변경은 저장 전에 먼저 적용하고, 플레이어가 15초 안에 확정하지 않으면 이전 설정으로 되돌린다. 확정 시 디스크 저장이 실패하면 즉시 이전 화면으로 복원하고 `preview_failed(error)`를 알린다(확인창은 앱 수명 레이어에 떠 있어 장면 전환과 무관하게 동작).
- **단축키 즉시 전환**: `toggle_fullscreen()`(`F11` / `Alt+Enter`)은 모니터 해상도를 바꾸지 않는 창 ↔ 테두리 없는 전체 화면 전환이므로 확인창 없이 `Settings`에 먼저 기록한 뒤 적용한다(저장 실패 시 화면 전환 중단 및 오류 반환).
- **창 위치 및 크기 동기화**: VSync·FPS만 변경할 때는 창 위치를 재정렬하지 않으며, 전체 화면에서 창 모드로 복귀할 때는 직전 창 위치를 복원한다. 사용자가 마우스로 조절한 창 크기는 0.5초 디바운스 후 저장하되, 모니터 작업 영역(`usable`) 한계로 강제 축소된 크기는 기존 `window_size` 설정을 덮어쓰지 않는다.
- **`SettingsPanel` 연동**: `Settings.changed`로 외부 변경을 실시간 반영하고 사용자 지정 해상도·FPS 항목을 중복 없이 유지한다. 음량 슬라이더는 드래그 중 오디오 버스에 즉시 반영하고 드래그를 놓을 때 디스크에 한 번 기록한다.

`InputManager`는 공통 액션(`COMMON_ACTIONS`)과 `register_action()`으로 등록된 게임 액션의 바인딩을 관리한다. 기본값은 Project Settings의 Input Map을 따르며, Input Map에 없는 액션은 등록 시 전달된 기본 이벤트를 사용한다(`configure.gd`는 기존 바인딩을 보존하되 `controller_deadzone` 변경 시 기본 액션 데드존만 갱신). 시작 시 `ui_accept`·`ui_cancel`에 패드 `A`·`B` 버튼이 빠져 있으면 자동 보강하고 `ScrollContainer`에 `follow_focus`를 켜 패드만으로 모든 메뉴를 조작할 수 있게 한다.

- **장치군·슬롯 구조**: 키보드·마우스(`keyboard_mouse`)와 컨트롤러(`controller`)를 분리해 각 2개 슬롯(주 `0`, 보조 `1`)을 관리한다. `rebind()`는 해당 장치군의 지정 슬롯만 교체하고, `clear_slot()`은 액션의 마지막 남은 입력이나 `pause`의 유일한 키보드 입력 삭제를 방지한다. 키보드 입력은 `physical_keycode` 기준으로 정규화(`keycode=0`)해 키보드 배열이 바뀌어도 물리 위치를 유지하며, UI에는 현재 배열의 키 이름을 표시한다.
- **중복 검증 및 보존**: 동일 장치군 내 다른 액션이나 다른 슬롯에서 이미 사용 중인 입력은 `ERR_ALREADY_IN_USE`로 거부한다(`ui_*` 내장 액션은 재설정 제외). 바인딩이 비어 있는 액션은 빈 배열(`[]`)로 저장·복원하며, 설정 파일에 있지만 아직 등록되지 않은 액션 데이터는 유실 없이 보존했다가 등록 시점에 적용한다.
- **입력 캡처 규칙**: 캡처 중 `Ctrl`·`Shift`·`Alt`·`Meta` 단독 입력은 무시하고 조합 키 입력을 기다린다. `Esc`는 기본적으로 캡처를 취소하지만, `pause` 액션의 다른 슬롯에 `Esc`가 없을 때는 단독 `Esc` 재할당을 허용한다. 장면 전환·포커스 상실·화면 확인창·종료 확인창이 뜨면 진행 중인 캡처는 자동 취소된다(게임패드는 `device=-1`로 모든 컨트롤러 입력을 수용하며, 로컬 다인용 컨트롤러 배정과 버튼 아이콘 에셋은 게임에서 확장).

## 공통 UI 문구

`PauseMenu`, `SettingsPanel`, `QuitDialogs`, 화면 미리보기 확인창, 로딩 및 시작 오류 화면은 모두 `ui/i18n/ui.csv`의 `UI_*` 번역 키(영어 / 한국어)를 사용한다. `Settings`의 `language` 변경 시 열린 UI 문구도 즉시 갱신된다. 신규 사용자의 초기 언어는 `OS.get_locale()`과 등록된 번역 리소스의 언어·스크립트·지역 일치도를 비교해 선택하며, 일치 항목이 없으면 프로젝트 fallback 로케일을 택한다. `SettingsPanel`의 언어 드롭다운은 등록된 모든 번역의 `UI_LANGUAGE_NAME`을 읽어 구성하고, 액션 이름은 `UI_ACTION_<ACTION>` 키가 없으면 식별자를 읽기 좋은 표기로 변환해 보여준다.

## 일시 정지·포커스·종료

`App`은 `menu`, `focus`, `overlay`, `quit_dialog` 등 일시 정지 이유 집합을 독립 관리한다. 활성 이유가 하나라도 있으면 `SceneTree`를 멈추고 모두 해제될 때 재개하며 `pause_reason_changed(reason, active)`를 내보낸다(외부 코드가 독자적으로 멈춘 트리는 `App`이 임의로 풀지 않음). 공통 매니저와 일시 정지 메뉴 UI는 `PROCESS_MODE_ALWAYS`로 동작한다.

- **`PauseMenu`**: `menu` 이유와 표시 상태를 양방향 동기화한다. 열려 있을 때 `pause` 액션과 `ui_cancel`(패드 `B` 등)로 설정 서브 화면 및 메뉴를 닫을 수 있으며, 장면 전환 등으로 트리에서 제거되면 자신이 켠 `menu` 이유를 정리한다. 장면 전환·키 캡처·화면 확인창·종료 확인창 활성화 중에는 `pause` 입력을 무시한다.
- **포커스 전환 및 오디오 일시 정지**: 창 포커스를 잃으면 변경된 세이브를 즉시 저장한다. `pause_on_focus_loss`는 게임 시뮬레이션 정지를, `mute_on_focus_loss`는 전체 버스(`BGM`·`SFX`·`UI`) 음소거를 각각 제어한다. 반면 `menu`·`overlay`·`quit_dialog` 같은 일반 일시 정지에서는 메뉴 조작음이 들리도록 `BGM`·`SFX`만 멈추고 `UI` 사운드는 유지한다(`SFX`와 `UI` 동시 재생 풀도 분리). `AudioManager`는 일시 정지 중 새로 호출된 스트림에도 정지 상태를 유지했다가 해제 시 이어 재생하며, 동일 `BGM` 재호출 시 `play_bgm(stream, true)`일 때만 처음부터 다시 재생한다.

창 닫기 및 종료 흐름:

1. `App.quit_requested` 구독자가 있으면 해당 핸들러(일반적으로 `App.dialogs.confirm_quit()`)에 위임하고, 구독자가 없으면 `App`이 곧바로 저장 후 종료를 시도한다(이미 종료·실패 대화상자가 열려 있으면 중복 표시 생략).
2. `request_quit()` 중 세이브 저장이 실패하면 종료를 중단하고 `quit_failed(error)`를 내보낸다. 별도 구독자가 없으면 `App.dialogs`가 머무르기·재시도·저장 없이 종료 선택창을 띄우고, 커스텀 구독자가 있으면 `quit_dialog` 일시 정지를 해제해 제어권을 넘긴다.
3. `quit_without_saving()`은 플레이어가 명시적으로 저장 포기를 선택했을 때만 호출한다.
4. `App` 초기화 전이나 초기화 훅 실패 상태에서는 보호할 런타임 진행 데이터가 없으므로 즉시 종료를 허용한다(OS 강제 종료 시의 마지막 `flush`는 보장하지 않음).

## 선택적 ESD 요청

`StoreService`는 논리 업적·리더보드 ID를 플랫폼 ID로 매핑한 뒤 유한 대기열(`MAX_QUEUE_SIZE`)에 넣어 순차 처리한다(초과 시 `ERR_BUSY`). 메서드 반환값 `OK`는 대기열 등록 성공을 뜻하며, 최종 결과는 `request_id`로 매칭된 비동기 시그널(`request_succeeded` / `request_failed`)로 전달된다. 타임아웃 이후 뒤늦게 도착하거나 중복된 콜백은 폐기되어 후속 요청 결과에 영향을 주지 않는다.

Mock Adapter는 현재 세션 메모리에서만 동작하며 결과에 `mock=true`를 표시한다. 실제 스토어 Adapter(내장 `SteamStoreAdapter` 포함)는 SDK 초기화·유저 스탯 준비·점수 업로드 정책·콜백 폴링·정상 종료를 플랫폼 규약에 맞게 구현해야 한다(Steam Cloud·DLC·DRM·멀티플레이 매치메이킹은 기본 API 범위 밖이며 세부 절차는 [Steam 연결 안내](STEAM.md) 참고).
