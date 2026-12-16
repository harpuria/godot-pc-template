## GodotSteam 없이 Steam Adapter의 등록 조건, 플러그인 부재 처리, 비동기 콜백 연결을 대역(FakeSteam)으로 검사한다.
## 실제 Steam 클라이언트·Steamworks 서버 동작은 검사하지 않는다(docs/STEAM.md의 실기기 점검 참고).
extends Node

## GodotSteam 싱글턴의 함수·신호 이름과 인수를 흉내 낸다. 콜백은 테스트가 직접 emit한다.
class FakeSteam extends RefCounted:
	signal user_stats_stored(game_id: int, result: int)
	signal leaderboard_find_result(leaderboard_handle: int, found: int)
	signal leaderboard_score_uploaded(success: int, this_handle: int, this_score: Dictionary)
	signal overlay_toggled(active: bool, user_initiated: bool, app_id: int)
	var init_status := 0
	var init_args: Array = []
	var callbacks_run := 0
	var known: Dictionary = {"ACH_WIN": false, "ACH_OLD": true}
	var set_calls: Array[String] = []
	var store_calls := 0
	var find_calls: Array[String] = []
	var uploads: Array = []
	var overlays: Array[String] = []
	var overlay_enabled := true
	var shutdown_calls := 0

	func steamInitEx(app_id: int = 0, embed_callbacks: bool = false) -> Dictionary:
		init_args = [app_id, embed_callbacks]
		return {"status": init_status, "verbal": "fake"}
	func run_callbacks() -> void:
		callbacks_run += 1
	func getAchievement(achievement_name: String) -> Dictionary:
		return {"ret": known.has(achievement_name), "achieved": bool(known.get(achievement_name, false))}
	func setAchievement(achievement_name: String) -> bool:
		set_calls.append(achievement_name)
		return known.has(achievement_name)
	func storeStats() -> bool:
		store_calls += 1
		return true
	func findLeaderboard(leaderboard_name: String) -> void:
		find_calls.append(leaderboard_name)
	func uploadLeaderboardScore(score: int, keep_best: bool = false, details: PackedInt32Array = PackedInt32Array(), handle: int = 0) -> void:
		uploads.append([score, keep_best, details, handle])
	func isOverlayEnabled() -> bool:
		return overlay_enabled
	func activateGameOverlay(type: String) -> void:
		overlays.append(type)
	func getSteamID() -> int:
		return 76561197960287930
	func steamShutdown() -> void:
		shutdown_calls += 1

var _checks := 0
var _failures := 0
var _succeeded: Array[Dictionary] = []
var _failed: Array[Dictionary] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _run() -> void:
	_registration_checks()
	_absent_plugin_checks()
	await _fake_steam_checks()
	await _stale_callback_checks()
	print("STEAM_ADAPTER: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(0 if _failures == 0 else 1)

func _registration_checks() -> void:
	_check(SteamStoreAdapter.should_register("steam", true, "native"), "Steam channel + store + native registers")
	for combo in [["standalone", true, "native"], ["itch", true, "native"], ["steam", false, "native"], ["steam", true, "mock"], ["steam", true, "disabled"]]:
		_check(not SteamStoreAdapter.should_register(combo[0], combo[1], combo[2]), "No registration for %s" % [combo])
	var saved := {}
	for key in [["features", "store_enabled"], ["distribution", "channel"], ["services", "mode"]]:
		saved[key] = GameConfig.value(key[0], key[1], null)
	App._registered_store_adapter = null
	# 템플릿 기본값(store 꺼짐, mode=disabled, channel=auto)에서는 아무것도 등록하지 않는다.
	GameConfig.config.set_value("features", "store_enabled", false)
	GameConfig.config.set_value("distribution", "channel", "auto")
	GameConfig.config.set_value("services", "mode", "disabled")
	_check(SteamStoreAdapter.register_if_configured() == OK and App._registered_store_adapter == null, "Default config registers nothing")
	GameConfig.config.set_value("features", "store_enabled", true)
	GameConfig.config.set_value("distribution", "channel", "steam")
	GameConfig.config.set_value("services", "mode", "native")
	_check(SteamStoreAdapter.register_if_configured() == OK and App._registered_store_adapter is SteamStoreAdapter, "Steam + native config registers the Steam adapter")
	_check(preload("res://scenes/bootstrap.gd").run_init_script("res://game/game_init.gd") == OK, "Template init hook accepts the Steam configuration")
	App._registered_store_adapter = null
	for key in saved:
		GameConfig.config.set_value(key[0], key[1], saved[key])

func _absent_plugin_checks() -> void:
	if Engine.has_singleton(SteamStoreAdapter.SINGLETON):
		# GodotSteam을 설치한 로컬 환경에서는 실제 Steam 초기화를 시도하지 않도록 건너뛴다.
		print("STEAM_ADAPTER: GodotSteam installed; plugin-absent checks skipped")
		return
	var adapter := SteamStoreAdapter.new()
	_check(not adapter.initialize(), "Missing GodotSteam leaves the adapter uninitialized")
	_check(adapter.capabilities().values().all(func(value: bool) -> bool: return not value) and adapter.user_id().is_empty(), "Missing GodotSteam reports no capabilities")
	var service := StoreService.new()
	add_child(service)
	service.initialize("steam", true, SteamStoreAdapter.new(), {"WIN": "ACH_WIN"}, {})
	_check(not service.available and service.unlock_achievement("WIN") == ERR_UNAVAILABLE, "Store stays unavailable without GodotSteam")
	service.free()
	var failing := FakeSteam.new()
	failing.init_status = 2
	_check(not SteamStoreAdapter.new(0, true, failing).initialize(), "steamInitEx failure (Steam not running) leaves the store unavailable")

func _fake_steam_checks() -> void:
	var steam := FakeSteam.new()
	var adapter := SteamStoreAdapter.new(480, true, steam)
	var service := _service(adapter, 5.0)
	_check(service.available and steam.init_args == [480, false], "Adapter initializes with the configured app ID and runs callbacks itself")
	_check(service.supports("achievements") and service.supports("leaderboards") and service.supports("overlay"), "Initialized adapter supports all three features")
	_check(service.user_id() == "76561197960287930", "user_id returns the Steam ID")
	# process_frame는 노드의 _process보다 먼저 오므로 두 프레임을 기다린다.
	await get_tree().process_frame
	await get_tree().process_frame
	_check(steam.callbacks_run > 0, "poll() calls run_callbacks")

	_check(service.unlock_achievement("WIN") == OK, "Achievement request accepted")
	await get_tree().process_frame
	_check(steam.set_calls == ["ACH_WIN"] and steam.store_calls == 1 and _succeeded.is_empty(), "Achievement waits for user_stats_stored before completing")
	steam.user_stats_stored.emit(480, SteamStoreAdapter.RESULT_OK)
	_check(_succeeded.size() == 1 and _succeeded[-1].operation == "achievement", "user_stats_stored(RESULT_OK) completes the achievement")
	_check(service.unlock_achievement("OLD") == OK, "Already unlocked achievement accepted")
	await get_tree().process_frame
	_check(_succeeded.size() == 2 and _succeeded[-1].result.get("already_unlocked", false) and steam.set_calls.size() == 1, "Already unlocked achievement completes without storeStats")
	_check(service.unlock_achievement("MISSING") == OK, "Unmapped Steam achievement request accepted")
	await get_tree().process_frame
	_check(_failed.size() == 1 and _failed[-1].error == ERR_DOES_NOT_EXIST, "Achievement unknown to Steam fails")
	_check(service.unlock_achievement("WIN") == OK, "Second store attempt accepted")
	await get_tree().process_frame
	steam.user_stats_stored.emit(480, 2)
	_check(_failed.size() == 2 and _failed[-1].error == ERR_CANT_CREATE, "Failed stats store reports request_failed")

	_check(service.submit_score("BEST", 120) == OK, "Score request accepted")
	await get_tree().process_frame
	_check(steam.find_calls == ["BestScore"] and steam.uploads.is_empty(), "Leaderboard handle looked up first")
	steam.leaderboard_find_result.emit(55, 1)
	_check(steam.uploads.size() == 1 and steam.uploads[0][0] == 120 and steam.uploads[0][1] == true and steam.uploads[0][3] == 55, "Score uploaded to the found handle with keep_best")
	var before := _succeeded.size()
	steam.leaderboard_score_uploaded.emit(1, 55, {"score": 120, "score_changed": 1, "global_rank_new": 3, "global_rank_prev": 0})
	_check(_succeeded.size() == before + 1 and _succeeded[-1].result.get("global_rank_new", 0) == 3, "leaderboard_score_uploaded completes with the new rank")
	_check(service.submit_score("BEST", 90) == OK, "Second score accepted")
	await get_tree().process_frame
	_check(steam.find_calls.size() == 1 and steam.uploads.size() == 2, "Cached leaderboard handle reused")
	steam.leaderboard_score_uploaded.emit(0, 55, {})
	_check(_failed[-1].operation == "score" and _failed[-1].error == ERR_CANT_CREATE, "Failed upload reports request_failed")
	_check(service.submit_score("NOBOARD", 1) == OK, "Score for missing board accepted")
	await get_tree().process_frame
	steam.leaderboard_find_result.emit(0, 0)
	_check(_failed[-1].error == ERR_DOES_NOT_EXIST, "Missing leaderboard fails")

	var overlay_states: Array[bool] = []
	service.overlay_changed.connect(func(open: bool): overlay_states.append(open))
	_check(service.open_overlay("friends") == OK, "Overlay request accepted")
	await get_tree().process_frame
	_check(steam.overlays == ["friends"] and _succeeded[-1].operation == "overlay", "Overlay request delivered to activateGameOverlay")
	steam.overlay_toggled.emit(true, true, 480)
	steam.overlay_toggled.emit(false, true, 480)
	_check(overlay_states == [true, false], "overlay_toggled forwarded as overlay_changed")
	steam.overlay_enabled = false
	_check(service.open_overlay("achievements") == OK, "Overlay request accepted while disabled")
	await get_tree().process_frame
	_check(_failed[-1].operation == "overlay" and _failed[-1].error == ERR_UNAVAILABLE and steam.overlays.size() == 1, "Disabled Steam overlay reports failure")
	service.free()
	_check(steam.shutdown_calls == 1 and not steam.user_stats_stored.is_connected(adapter._on_user_stats_stored), "Shutdown disconnects signals and shuts Steam down")

func _stale_callback_checks() -> void:
	var steam := FakeSteam.new()
	var service := _service(SteamStoreAdapter.new(0, true, steam), 1.0)
	_succeeded.clear()
	_failed.clear()
	_check(service.unlock_achievement("WIN") == OK, "Request that will time out accepted")
	await get_tree().create_timer(1.15, true).timeout
	_check(_failed.size() == 1 and _failed[-1].error == ERR_TIMEOUT, "StoreService times out a silent Steam call")
	_check(service.unlock_achievement("WIN") == OK, "Request after timeout accepted")
	await get_tree().process_frame
	_check(steam.set_calls.size() == 1, "Next request waits while the timed-out call is outstanding")
	steam.user_stats_stored.emit(0, SteamStoreAdapter.RESULT_OK)
	_check(_succeeded.is_empty() and steam.set_calls.size() == 2, "Late callback is discarded and the waiting request starts")
	steam.user_stats_stored.emit(0, SteamStoreAdapter.RESULT_OK)
	_check(_succeeded.size() == 1, "Fresh callback completes the newer request")
	service.free()

func _service(adapter: SteamStoreAdapter, timeout: float) -> StoreService:
	var service := StoreService.new()
	add_child(service)
	service.initialize("steam", true, adapter, {"WIN": "ACH_WIN", "OLD": "ACH_OLD", "MISSING": "ACH_MISSING"},
		{"BEST": "BestScore", "NOBOARD": "NoBoard"}, timeout)
	service.request_succeeded.connect(func(operation: String, logical_id: String, result: Dictionary):
		_succeeded.append({"operation": operation, "id": logical_id, "result": result}))
	service.request_failed.connect(func(operation: String, logical_id: String, error: int, message: String):
		_failed.append({"operation": operation, "id": logical_id, "error": error, "message": message}))
	return service

func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("CHECK FAILED: " + description)
