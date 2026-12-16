## GodotSteam GDExtension(4.24, Steamworks SDK 1.65)으로 Steam 업적·리더보드·오버레이를 StoreService 규약에 연결하는 Adapter이다.
## 플러그인이 없어도 스크립트는 열리며(Steam 함수는 이름으로만 호출), 이때 initialize()가 false를 반환해 게임은 스토어 없이 실행된다.
class_name SteamStoreAdapter
extends StoreAdapter

## GodotSteam이 등록하는 엔진 싱글턴 이름이다.
const SINGLETON := "Steam"
## SteamAPIInitResult의 STEAM_API_INIT_RESULT_OK 값이다.
const INIT_RESULT_OK := 0
## Steamworks EResult의 k_EResultOK(GodotSteam RESULT_OK) 값이다.
const RESULT_OK := 1
## StoreService가 timeout 처리한 요청의 Steam 콜백을 이 시간까지 기다린 뒤 버린다.
const STALE_SECONDS := 60.0
const OVERLAY_PAGES := {"achievements": "achievements", "friends": "friends"}

## 0이면 Steam 클라이언트가 실행할 때 넘긴 App ID(로컬 실행은 steam_appid.txt)를 쓴다.
var app_id := 0
## true면 기존 기록보다 좋은 점수만 리더보드에 남긴다.
var keep_best_score := true
var _steam: Object
var _initialized := false
## 실행 중인 요청: {"id", "operation", "name", "score", "age", "stale"}
var _current: Dictionary = {}
## 이전 요청의 콜백을 기다리는 동안 받은 다음 요청이다. StoreService가 한 번에 하나만 보내므로 하나면 충분하다.
var _deferred: Dictionary = {}
## Steam 리더보드 이름 → handle 캐시이다.
var _leaderboards: Dictionary = {}

## steam에는 테스트용 대역을 넣을 수 있다. 비우면 initialize()에서 GodotSteam 싱글턴을 찾는다.
func _init(steam_app_id: int = 0, keep_best: bool = true, steam: Object = null) -> void:
	app_id = steam_app_id
	keep_best_score = keep_best
	_steam = steam

## config/game.cfg의 [steam] 값으로 Adapter를 만든다.
static func from_config() -> SteamStoreAdapter:
	return SteamStoreAdapter.new(int(GameConfig.value("steam", "app_id", 0)), bool(GameConfig.value("steam", "keep_best_score", true)))

## Steam 채널이고 store_enabled=true, [services] mode="native"일 때만 등록 대상이다.
static func should_register(channel: String, store_enabled: bool, mode: String) -> bool:
	return channel == "steam" and store_enabled and mode == "native"

## 초기화 훅에서 호출한다. 조건이 맞지 않으면 아무것도 하지 않고 OK를 반환한다.
static func register_if_configured() -> Error:
	if not should_register(GameConfig.distribution_channel(), GameConfig.enabled("store"), str(GameConfig.value("services", "mode", "disabled"))):
		return OK
	return App.register_store_adapter(from_config())

## GodotSteam이 있고 steamInitEx가 성공했을 때만 true를 반환한다. 실패해도 게임은 스토어 없이 계속 실행된다.
func initialize() -> bool:
	if _initialized:
		return true
	if _steam == null:
		if not Engine.has_singleton(SINGLETON):
			push_warning("Steam store unavailable: GodotSteam is not installed (run tools/install_godotsteam.sh)")
			return false
		_steam = Engine.get_singleton(SINGLETON)
	if _steam == null or not _steam.has_method("steamInitEx"):
		push_warning("Steam store unavailable: the Steam singleton has no steamInitEx")
		return false
	var response: Variant = _steam.call("steamInitEx", app_id, false)
	var status := -1
	var verbal := ""
	if response is Dictionary:
		status = int(response.get("status", -1))
		verbal = str(response.get("verbal", ""))
	if status != INIT_RESULT_OK:
		push_warning("Steam store unavailable: steamInitEx status %d %s" % [status, verbal])
		return false
	_connect_signal("user_stats_stored", _on_user_stats_stored)
	_connect_signal("leaderboard_find_result", _on_leaderboard_find_result)
	_connect_signal("leaderboard_score_uploaded", _on_leaderboard_score_uploaded)
	_connect_signal("overlay_toggled", _on_overlay_toggled)
	_initialized = true
	AppLogger.info("Steam", "Initialized (app_id=%d)" % app_id)
	return true

## 초기화된 Steam API로 업적·리더보드·오버레이를 지원한다.
func capabilities() -> Dictionary:
	return {"achievements": _initialized, "leaderboards": _initialized, "overlay": _initialized}

## Steam 계정 ID(64비트)를 문자열로 반환한다. 저장 폴더를 계정별로 나눌 때 쓴다.
func user_id() -> String:
	if not _initialized:
		return ""
	for method in ["getSteamID", "get_current_steam_id"]:
		if _steam.has_method(method):
			var steam_id := int(_steam.call(method))
			return str(steam_id) if steam_id != 0 else ""
	return ""

## StoreService가 보낸 요청을 실행한다. 업적·점수는 Steam 콜백이 온 뒤에만 completed를 보낸다.
func execute(request_id: int, operation: String, payload: Dictionary) -> void:
	if not _initialized:
		completed.emit(request_id, {"error": ERR_UNAVAILABLE, "message": "Steam is not initialized"})
		return
	if not _current.is_empty():
		# StoreService는 이전 요청을 timeout 처리한 뒤에만 다음 요청을 보낸다. 늦은 콜백이 새 요청을 완료하지 않도록
		# 이전 요청을 stale로 표시하고, 그 콜백이 오거나 STALE_SECONDS가 지난 뒤 새 요청을 시작한다.
		_current.stale = true
		_deferred = {"id": request_id, "operation": operation, "payload": payload.duplicate(true)}
		return
	_start(request_id, operation, payload)

## Steam 콜백을 처리하고, 오래 응답이 없는 요청을 정리한다. 일시 정지 중에도 StoreService가 매 프레임 호출한다.
func poll(delta: float) -> void:
	if not _initialized:
		return
	_steam.call("run_callbacks")
	if _current.is_empty():
		return
	_current.age = float(_current.age) + delta
	if float(_current.age) >= STALE_SECONDS:
		_finish({"error": ERR_TIMEOUT, "message": "Steam callback did not arrive"})

## 신호 연결을 끊고 Steam API를 종료한다.
func shutdown() -> void:
	if not _initialized:
		return
	for pair in [["user_stats_stored", _on_user_stats_stored], ["leaderboard_find_result", _on_leaderboard_find_result],
			["leaderboard_score_uploaded", _on_leaderboard_score_uploaded], ["overlay_toggled", _on_overlay_toggled]]:
		if _steam.has_signal(pair[0]) and _steam.is_connected(pair[0], pair[1]):
			_steam.disconnect(pair[0], pair[1])
	if _steam.has_method("steamShutdown"):
		_steam.call("steamShutdown")
	_initialized = false
	_current.clear()
	_deferred.clear()

func _connect_signal(signal_name: String, callable: Callable) -> void:
	if _steam.has_signal(signal_name) and not _steam.is_connected(signal_name, callable):
		_steam.connect(signal_name, callable)

func _start(request_id: int, operation: String, payload: Dictionary) -> void:
	match operation:
		"achievement":
			_start_achievement(request_id, str(payload.get("id", "")))
		"score":
			_start_score(request_id, str(payload.get("id", "")), payload.get("score", 0))
		"overlay":
			_open_overlay(request_id, str(payload.get("page", "")))
		_:
			completed.emit(request_id, {"error": ERR_INVALID_PARAMETER, "message": "Unsupported operation"})

# 업적: 상태 확인 → setAchievement → storeStats → user_stats_stored(RESULT_OK)에서 완료한다.
func _start_achievement(request_id: int, achievement: String) -> void:
	if achievement.is_empty():
		completed.emit(request_id, {"error": ERR_INVALID_PARAMETER, "message": "Empty achievement name"})
		return
	if _steam.has_method("getAchievement"):
		var state: Variant = _steam.call("getAchievement", achievement)
		if state is Dictionary:
			if not bool(state.get("ret", false)):
				completed.emit(request_id, {"error": ERR_DOES_NOT_EXIST, "message": "Steam achievement not found: " + achievement})
				return
			if bool(state.get("achieved", false)):
				completed.emit(request_id, {"error": OK, "already_unlocked": true})
				return
	if not bool(_steam.call("setAchievement", achievement)):
		completed.emit(request_id, {"error": ERR_CANT_CREATE, "message": "setAchievement failed: " + achievement})
		return
	_current = {"id": request_id, "operation": "achievement", "name": achievement, "age": 0.0, "stale": false}
	if not bool(_steam.call("storeStats")):
		_finish({"error": ERR_CANT_CREATE, "message": "storeStats failed"})

# 리더보드: handle 조회(findLeaderboard) → uploadLeaderboardScore → leaderboard_score_uploaded에서 완료한다.
func _start_score(request_id: int, board: String, raw_score: Variant) -> void:
	if board.is_empty() or not raw_score is int or int(raw_score) < -2147483648 or int(raw_score) > 2147483647:
		completed.emit(request_id, {"error": ERR_INVALID_PARAMETER, "message": "Invalid leaderboard name or 32-bit score"})
		return
	_current = {"id": request_id, "operation": "score", "name": board, "score": int(raw_score), "age": 0.0, "stale": false}
	if _leaderboards.has(board):
		_upload_score()
	else:
		_steam.call("findLeaderboard", board)

func _upload_score() -> void:
	_steam.call("uploadLeaderboardScore", int(_current.score), keep_best_score, PackedInt32Array(), int(_leaderboards[_current.name]))

# 오버레이: Steam에 요청을 전달하면 완료한다. 실제 창 표시는 overlay_toggled로 알 수 있다.
func _open_overlay(request_id: int, page: String) -> void:
	if not OVERLAY_PAGES.has(page):
		completed.emit(request_id, {"error": ERR_INVALID_PARAMETER, "message": "Unsupported overlay page"})
		return
	if _steam.has_method("isOverlayEnabled") and not bool(_steam.call("isOverlayEnabled")):
		completed.emit(request_id, {"error": ERR_UNAVAILABLE, "message": "Steam overlay is disabled"})
		return
	_steam.call("activateGameOverlay", OVERLAY_PAGES[page])
	completed.emit(request_id, {"error": OK, "page": page})

## 현재 요청을 끝낸다. stale 요청이면 결과를 버리고, 기다리던 다음 요청을 시작한다.
func _finish(result: Dictionary) -> void:
	if _current.is_empty():
		return
	var finished := _current
	_current = {}
	if not bool(finished.stale):
		completed.emit(int(finished.id), result)
	if not _deferred.is_empty():
		var next := _deferred
		_deferred = {}
		_start(int(next.id), str(next.operation), next.payload)

func _on_user_stats_stored(_game_id: int = 0, result: int = 0) -> void:
	if _current.get("operation", "") != "achievement":
		return
	if result == RESULT_OK:
		_finish({"error": OK, "achievement": _current.name})
	else:
		_finish({"error": ERR_CANT_CREATE, "message": "Steam stats store failed (result %d)" % result})

func _on_leaderboard_find_result(handle: int = 0, found: int = 0) -> void:
	if _current.get("operation", "") != "score" or _leaderboards.has(_current.name):
		return
	if found != 1 or handle == 0:
		_finish({"error": ERR_DOES_NOT_EXIST, "message": "Steam leaderboard not found: " + str(_current.name)})
		return
	_leaderboards[_current.name] = handle
	if bool(_current.stale):
		_finish({})
		return
	_upload_score()

func _on_leaderboard_score_uploaded(success: int = 0, this_handle: int = 0, this_score: Dictionary = {}) -> void:
	if _current.get("operation", "") != "score" or int(_leaderboards.get(_current.name, -1)) != this_handle:
		return
	if success == 1:
		_finish({"error": OK, "score_changed": bool(this_score.get("score_changed", 0)),
			"global_rank_new": int(this_score.get("global_rank_new", 0)), "global_rank_prev": int(this_score.get("global_rank_prev", 0))})
	else:
		_finish({"error": ERR_CANT_CREATE, "message": "Steam leaderboard upload failed"})

func _on_overlay_toggled(active: bool = false, _user_initiated: bool = false, _app_id: int = 0) -> void:
	overlay_changed.emit(active)
