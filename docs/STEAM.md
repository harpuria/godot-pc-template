# 선택적 Steam 연결 안내

템플릿에는 [GodotSteam](https://codeberg.org/godotsteam/godotsteam) GDExtension용 `SteamStoreAdapter`(`services/store/steam_store_adapter.gd`)가 들어 있지만, GodotSteam 플러그인과 Steamworks 재배포 파일은 **저장소에 포함하지 않는다**. 게임 코드는 배포 채널과 무관하게 항상 `App.store`를 호출하며, 실제 Steam 업적·리더보드·오버레이는 아래 [Steam 켜기](#steam-켜기) 절차대로 플러그인을 설치하고 설정을 바꿨을 때 활성화된다. 기본값(`store_enabled=false`, `mode="disabled"`)에서는 Adapter를 등록하지 않고 스토어를 초기화하지 않는다. Debug의 `mode="mock"`에서는 Mock, 그 외에는 `available = false`로 동작한다.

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

## 포함된 GodotSteam Adapter

| 항목 | 값 |
| --- | --- |
| 플러그인 | GodotSteam **4.24** GDExtension(Steamworks SDK 1.65, Godot 4.4 이상, MIT) |
| 고정 정보 | `tools/godotsteam.lock`(버전, Codeberg 릴리스 URL, SHA-256) |
| 설치 위치 | `addons/godotsteam/`(`.gitignore` 대상, `tools/install_godotsteam.sh`로 설치) |
| Adapter | `services/store/steam_store_adapter.gd`(`SteamStoreAdapter`) |
| 등록 | `game/game_init.gd`가 `SteamStoreAdapter.register_if_configured()` 호출 |
| 설정 | `config/game.cfg`의 `[steam] app_id`, `keep_best_score` |

`SteamStoreAdapter`는 GodotSteam의 `Steam` 싱글톤을 이름으로만 호출하므로 플러그인이 없어도 프로젝트가 열리고 검사가 통과한다. 등록 조건은 **Steam 채널 + `store_enabled=true` + `mode="native"`** 세 가지가 모두 맞을 때뿐이며, 이때 플러그인이 없거나 Steam 클라이언트가 꺼져 있으면 경고 한 줄을 남기고 `available = false`로 게임을 계속 실행한다.

| 작업 | Steam 호출 순서 | 완료 시점 |
| --- | --- | --- |
| 초기화 | `steamInitEx(app_id, false)` | 결과 `status`가 0일 때만 `available = true` |
| 업적 | `getAchievement` → `setAchievement` → `storeStats` | `user_stats_stored` 결과가 성공일 때. 이미 해제된 업적은 바로 성공(`already_unlocked`), 없는 이름은 `ERR_DOES_NOT_EXIST` |
| 리더보드 | `findLeaderboard`(핸들 캐시) → `uploadLeaderboardScore` | `leaderboard_score_uploaded` 성공일 때. 결과에 `score_changed`, `global_rank_new`, `global_rank_prev` 포함 |
| 오버레이 | `activateGameOverlay("achievements" / "friends")` | 호출 직후. 오버레이가 꺼져 있으면 `ERR_UNAVAILABLE` |
| 매 프레임 | `run_callbacks()` | `poll()`에서 호출(일시 정지 중에도 동작) |
| 종료 | 시그널 연결 해제 → `steamShutdown()` | 앱 종료 시 |

Steam 유저 스탯은 SDK 1.61부터 자동 동기화되므로 `requestCurrentStats`를 부르지 않는다. 리더보드 업로드는 Steam이 10분에 10회로 제한하므로 게임은 판마다 한 번 정도만 점수를 보낸다. `StoreService` 타임아웃 뒤에 늦게 온 콜백은 버리고, 그다음 요청은 앞 요청이 정리된 뒤 실행한다.

## Steam 켜기

macOS 터미널에서 프로젝트 폴더를 기준으로 실행한다.

1. **플러그인 설치**: `tools/install_godotsteam.sh`를 실행한다. 잠금 파일의 SHA-256과 일치하는 파일만 `addons/godotsteam/`에 설치한다.
   - 4.24의 해시는 이미 기록되어 있어 바로 설치된다. 받은 파일의 해시가 다르면 파일을 지우고 설치를 멈춘다.
   - 다른 버전으로 바꿀 때는 `version`·`url`을 함께 고치고 `sha256`을 비운 뒤, 신뢰할 수 있는 Mac에서 `tools/install_godotsteam.sh --pin`으로 새 해시를 기록하고 바뀐 `tools/godotsteam.lock`을 커밋한다. `sha256`이 비어 있는 동안에는 일반 설치를 거부한다. 지우려면 `--remove`를 쓴다.
2. **리소스 임포트**: `godot --headless --path . --editor --import --quit`를 한 번 실행해 GDExtension을 등록한다.
3. **설정 변경**: `config/game.cfg`에서 다음 값을 바꾼다.
   - `[features] store_enabled=true`, `[services] mode="native"`
   - `[store] achievement_ids`, `leaderboard_ids`에 Steamworks의 API 이름을 매핑
   - `[steam] app_id`에 Steamworks App ID(0이면 Steam 클라이언트가 넘긴 값 사용)
4. **로컬 실행용 App ID**: 프로젝트 폴더에 `steam_appid.txt`를 만들고 App ID 한 줄을 적는다(아직 앱이 없으면 Valve 테스트 앱 `480`). 이 파일은 Git과 export에서 모두 제외되며 출시 빌드에는 넣지 않는다.
5. **프리셋 갱신**: `godot --headless --path . --script res://tools/configure.gd`를 실행한다.
6. **검사**: `tools/validate.sh`를 실행한다. `steam-adapter` 검사는 가짜 Steam 객체로 Adapter 흐름을 확인할 뿐, 실제 Steam 서버 동작은 7단계에서 직접 확인한다.
7. **에디터 실행 확인**: Steam 클라이언트에 로그인한 상태에서 `[distribution] channel="steam"`으로 F5 실행한다. 로그에 `[Steam] Initialized (app_id=…)`가 보이고, 업적 해제·점수 등록·Shift+Tab 오버레이가 동작하는지 확인한다.

GodotSteam이 Project Settings에 추가하는 **Steam > Initialization**(시작 시 자동 초기화, 콜백 내장)은 켜지 않는다. 초기화와 `run_callbacks()`는 Adapter가 직접 하므로, 켜면 두 번 초기화되거나 콜백이 두 곳에서 처리된다.

### 채널 분리

- `steam_only_filter="addons/godotsteam/*"`가 기본값이라 Standalone·Itch preset에서는 GodotSteam 폴더가 빠진다. Godot은 export에 포함된 `.gdextension`만 패키지에 넣으므로 Steam 라이브러리도 함께 빠진다.
- Steam preset에는 Godot이 자기 OS용 라이브러리만 복사한다(Windows는 `godotsteam` DLL과 `steam_api64.dll`, macOS는 `.app` 안의 framework와 `libsteam_api.dylib`). GodotSteam 전용 export template이 아니라 일반 Godot 4.7.2 export template을 쓴다.
- 업스트림 zip에 들어 있는 Linux 라이브러리는 설치는 되지만 저장소에 커밋되지 않으며, Linux preset을 추가하지 않는 한 쓰이지 않는다.

### macOS 서명

- `configure.gd`는 `macOS Steam` preset에만 `codesign/entitlements/disable_library_validation`과 `codesign/entitlements/allow_dyld_environment_variables`를 기본값 `true`로 넣는다. 앞의 것은 팀 ID가 다른 Steam 라이브러리를 불러오기 위해, 뒤의 것은 Steam 오버레이 주입을 위해 필요하다. 직접 바꾼 값은 다시 덮어쓰지 않는다.
- 공개 배포용 Developer ID 서명은 `codesign/codesign`을 **Xcode codesign**(3)으로 둔다. 내장 rcodesign은 `.app` 안의 framework·dylib 서명을 지원하지 않는다.
- GodotSteam 안내대로 `addons/godotsteam/osx/libgodotsteam.macos.template_release.framework`를 export 전에 같은 Developer ID로 서명해 두면 Library Validation 예외 없이도 로드 문제를 줄일 수 있다. 서명·공증 전체 절차는 [배포 안내](DISTRIBUTION.md)를 따른다.

### 실기기 점검

테스트 계정으로 Windows·macOS의 Debug·Release 빌드를 Steam에서 실행해 초기화, 업적·리더보드 콜백, 오프라인 실행, 오버레이 일시 정지, 정상 종료를 확인한다. 결과는 게임의 `docs/VALIDATION.md`에 기록한다.

### 다른 플러그인으로 바꿀 때

GodotSteam 대신 다른 Steamworks 바인딩을 쓰려면 `StoreAdapter`를 상속한 Adapter를 `game/platform/`에 작성하고, `game/game_init.gd`에서 `SteamStoreAdapter.register_if_configured()` 대신 그 Adapter를 `App.register_store_adapter()`로 등록한다. 의존성 기록은 [새 의존성을 추가할 때](DEPENDENCIES.md#새-의존성을-추가할-때)를 따른다.

## Adapter 구현 규약

- `initialize()`는 SDK가 정상 준비되었을 때만 `true`를 반환한다(`store_enabled=false`이면 호출되지 않음).
- `execute(id, operation, payload)`에는 `"achievement"`, `"score"`, `"overlay"` 작업과 매핑된 페이로드가 전달된다.
- 동기 SDK 함수가 즉시 성공을 반환했더라도 **비동기 스토어 콜백이 완료되기 전에 `completed`를 먼저 보내지 않는다.** 완료 시 `completed.emit(id, {"error": OK, ...})`, 실패 시 `{"error": ERR_..., "message": ...}`를 내보낸다.
- 타임아웃 이후 뒤늦게 도착한 OS 콜백을 새 요청 ID에 재사용해서는 안 된다.
- 업적은 유저 스탯 수신 확인 → 설정 → 서버 저장 완료까지, 리더보드는 보드 핸들 조회 → 점수 업로드 완료까지 연결한다. `poll(delta)`는 일시 정지 중에도 매 프레임 호출된다([Steamworks 초기화 가이드](https://partner.steamgames.com/doc/sdk/api#initialization_and_shutdown)).
- 로컬 테스트용 `steam_appid.txt`와 설치한 `addons/godotsteam/`은 `.gitignore`에 등록되어 있고(`steam_appid.txt`는 export에서도 제외), 계정 자격 증명이나 토큰은 설정 파일에 저장하지 않는다.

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
