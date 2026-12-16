# 선택적 Steam 연결 안내

템플릿에는 Steam 플러그인과 Steamworks SDK가 **기본 설치되어 있지 않다**. 게임 코드는 배포 채널과 무관하게 항상 `App.store`를 호출하며, 실제 Steam 업적·리더보드·오버레이는 아래 절차에 따라 검증된 `StoreAdapter`를 등록했을 때 활성화된다(`store_enabled=false` 기본값에서는 스토어를 초기화하지 않고, Debug의 `mode="mock"`에서는 Mock, 그 외에는 `available = false`로 동작).

## `App.store` API 요약

| API | 설명 |
| --- | --- |
| `App.store.channel` | 현재 배포 채널 (`standalone` / `itch` / `steam`) |
| `available`, `supports(feature)` | Adapter 초기화 성공 여부 및 개별 기능 지원 여부 |
| `is_mock()` | 개발용 Mock Adapter 사용 여부 |
| `user_id()` | 초기화된 Adapter가 반환하는 계정 식별자(미사용 시 `""`) |
| `unlock_achievement(logical_id)` | 논리 업적 ID 해제 요청 |
| `submit_score(logical_id, score)` | 논리 리더보드 ID에 정수 점수 등록 요청 |
| `open_overlay("achievements" / "friends")` | 스토어 오버레이 창 열기 요청 |
| `request_succeeded`, `request_failed` | 비동기 요청의 최종 완료·실패 시그널 |
| `overlay_changed(open)` | SDK 오버레이 열림·닫힘 알림(`App`의 `overlay` 일시 정지와 자동 연동) |

동작 방식:

- 메서드의 동기 반환값 `OK`는 **요청이 대기열에 접수되었다**는 뜻이다. 요청은 유한 대기열(`MAX_QUEUE_SIZE = 32`)에서 순서대로 하나씩 실행되며(초과 시 `ERR_BUSY`), 최종 성공·실패는 시그널로 전달된다.
- 타임아웃 이후 도착하거나 중복된 콜백은 `request_id` 대조를 통해 무시된다. 오버레이 호출 성공은 요청 전달만 의미할 뿐 실제 창 표시나 플레이어의 행동을 보장하지 않는다(Mock은 실제 창을 띄우지 않음).
- Mock은 Debug 빌드의 `mode="mock"`에서만 동작하며, Release 빌드에서는 스토어 SDK가 없어도 로컬 게임 플레이에 지장을 주지 않는다.

## 논리 ID 매핑

게임 코드에서는 스토어 종속 문자열 대신 논리 ID를 쓰고, `config/game.cfg`의 `[store]` 섹션에서 실제 Steamworks API 이름에 매핑한다.

```ini
[store]
achievement_ids={"FIRST_WIN": "ACH_FIRST_WIN"}
leaderboard_ids={"BEST_SCORE": "BestScore"}
timeout_seconds=15.0
```

게임 내 보상과 진행 상태는 반드시 `SaveManager`를 기준으로 저장하며, 스토어 업적 콜백에만 의존해 보상을 지급하지 않는다(DLC·결제·DRM·멀티플레이 매치메이킹은 현재 기본 API 범위 밖).

## 실제 Steam Adapter 연결 절차

1. **플러그인·SDK 선정**: Godot **4.7.2 Standard** 및 배포 대상(Windows `x86_64`, macOS `universal`, Linux preset을 추가했다면 Linux `x86_64`)을 지원하는 플러그인(예: GodotSteam)의 정확한 릴리스 버전, 라이선스, Steamworks SDK 버전을 확인한다([미포함 도구 및 SDK](DEPENDENCIES.md#미포함-도구-및-sdk-deferred) 참고).
2. **문서 기록**: `docs/DEPENDENCIES.md`와 `README.md`의 BOM 표에 채택한 버전·출처·라이선스·호환성 검증 결과를 기록한다.
3. **Adapter 구현**: `StoreAdapter`를 상속한 `game/platform/steam_adapter.gd`를 작성해 `initialize()`, `capabilities()`, `poll()`, `execute()`, `shutdown()`을 구현한다(여러 프로젝트에서 재사용할 검증된 구현이라면 `services/store/`로 승격 가능).
4. **초기화 훅 등록**: `game/game_init.gd`에서 Steam 채널일 때만 Adapter를 등록한다.

```gdscript
## Steam 채널에서만 검증된 SDK Adapter를 등록한다.
extends RefCounted

func before_app_initialize() -> Dictionary:
	if GameConfig.distribution_channel() == "steam":
		var script := load("res://game/platform/steam_adapter.gd") as Script
		if script == null or not script.can_instantiate():
			return {"error": ERR_CANT_CREATE}
		var adapter := script.new() as StoreAdapter
		return {"error": App.register_store_adapter(adapter)}
	return {"error": OK}
```

5. **설정 전환**: `config/game.cfg`에서 `[services] mode="native"`로 바꾼다. 에디터에서 테스트할 때는 `[distribution] channel="steam"`을 지정한다(export 빌드에서는 프리셋의 feature 태그가 우선 적용됨).
6. **타 채널 분리**: `steam_only_filter`에 Steam 애드온 경로(예: `addons/godotsteam/*`)를 지정해 Standalone·Itch 패키지에 SDK 바이너리가 섞이지 않게 하고, 플러그인 Autoload·GDExtension 초기화도 채널 조건을 타도록 설정한다.
7. **macOS 서명 확인**: 공증을 위해 Hardened Runtime을 켜면 서명 팀 ID가 다른 Steam 동적 라이브러리 로드가 거부될 수 있다. 동봉 라이브러리 재서명 또는 Library Validation 예외 entitlement를 설정하고 서명된 `.app`으로 초기화를 검증한다.
8. **실기기 점검**: 테스트 계정으로 각 OS의 Debug·Release 빌드에서 초기화, 비동기 콜백, 오프라인 실행, 오버레이 일시 정지, 정상 종료를 확인한다.

## Adapter 구현 규약

- `initialize()`는 SDK가 정상 준비되었을 때만 `true`를 반환한다(`store_enabled=false`이면 호출되지 않음).
- `execute(id, operation, payload)`에는 `"achievement"`, `"score"`, `"overlay"` 작업과 매핑된 페이로드가 전달된다.
- 동기 SDK 함수가 즉시 성공을 반환했더라도 **비동기 스토어 콜백이 완료되기 전에 `completed`를 먼저 보내지 않는다.** 완료 시 `completed.emit(id, {"error": OK, ...})`, 실패 시 `{"error": ERR_..., "message": ...}`를 내보낸다.
- 타임아웃 이후 뒤늦게 도착한 OS 콜백을 새 요청 ID에 재사용해서는 안 된다.
- 업적은 유저 스탯 수신 확인 → 설정 → 서버 저장 완료까지, 리더보드는 보드 핸들 조회 → 점수 업로드 완료까지 연결한다. `poll(delta)`는 일시 정지 중에도 매 프레임 호출된다([Steamworks 초기화 가이드](https://partner.steamgames.com/doc/sdk/api#initialization_and_shutdown)).
- 로컬 테스트용 `steam_appid.txt`는 `.gitignore`와 export 제외 필터에 이미 등록되어 있으며, 계정 자격 증명이나 토큰은 설정 파일에 저장하지 않는다.

## Steam Cloud 설정

기본 세이브는 로컬 JSON 파일이므로, SDK 코드 작성 없이도 Steamworks의 **Steam Auto-Cloud**만으로 세이브 동기화를 구성할 수 있다([Steam Cloud 공식 문서](https://partner.steamgames.com/doc/features/cloud)).

예를 들어 `app/data_directory="MyStudio/MyGame"`으로 설정했을 때 OS별 실제 세이브 경로는 다음과 같다([Godot 데이터 경로 문서](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html)):

| OS | 세이브 파일 위치 |
| --- | --- |
| Windows | `%APPDATA%/MyStudio/MyGame/saves/slot_1.json` |
| macOS | `~/Library/Application Support/MyStudio/MyGame/saves/slot_1.json` |
| Linux / Steam Deck | `~/.local/share/MyStudio/MyGame/saves/slot_1.json` |

Auto-Cloud 구성 요령:

- Windows용 기본 Root를 `AppDataRoaming` 하위 `MyStudio/MyGame/saves`(패턴 `*.json`)로 잡고, **같은 Root에 대한 OS Override**로 macOS는 `MacAppSupport`, Linux는 `LinuxXdgDataHome`을 연결해야 OS 간 세이브가 공유된다(OS마다 별도 Root를 따로 만들면 크로스 플랫폼 동기화가 되지 않음, [Root Overrides 문서](https://partner.steamgames.com/doc/features/cloud#root_overrides) 참고).
- 기기마다 달라야 하는 환경·입력 설정(`settings.cfg`, `input.cfg`)과 임시 파일(`*.tmp`)은 동기화 대상에서 제외한다.
- 한 PC의 같은 OS 계정을 여러 Steam 계정이 함께 쓰는 환경까지 지원하려면 `App.store.user_id()`를 활용해 계정별 하위 폴더와 Cloud 경로를 분리해야 한다. 공개 전 충돌 처리, 오프라인 플레이 후 재접속, OS 간 이동, 구버전 세이브 마이그레이션을 모두 검증한다.
