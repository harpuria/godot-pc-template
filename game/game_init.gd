## 게임 초기화 hook이다. App 초기화와 저장 읽기 전에 한 번 실행된다.
## 저장 schema·migration, 설정에서 바꿀 게임 입력 action, 검증한 스토어 Adapter를 여기서 등록한다.
extends RefCounted

func before_app_initialize() -> Dictionary:
	# 저장 구조를 바꾸면 버전을 올리고 이전 버전의 변환 함수를 등록한다.
	# SaveManager.schema_version = 2
	# SaveManager.register_migration(1, func(old: Dictionary) -> Dictionary:
	# 	old["difficulty"] = "normal"
	# 	return old)

	# 설정 화면에서 바꿀 수 있는 게임 action을 추가한다.
	# Project Settings → Input Map에 이미 정의한 action은 기본 입력 인수를 생략한다.
	# var error := InputManager.register_action(&"interact", [DefaultInput.key(KEY_E), DefaultInput.button(JOY_BUTTON_X)])
	# if error != OK:
	# 	return {"error": error}

	# Steam 채널 + [features] store_enabled=true + [services] mode="native"일 때만 GodotSteam Adapter를 등록한다.
	# 조건이 맞지 않으면 아무것도 하지 않는다. 플러그인이 없거나 Steam이 꺼져 있으면 게임은 스토어 없이 실행된다(docs/STEAM.md).
	var store_error := SteamStoreAdapter.register_if_configured()
	if store_error != OK:
		return {"error": store_error}

	# 실패하면 {"error": ERR_...}를 반환한다. 게임 진입이 차단되고 화면에 오류가 표시된다.
	return {"error": OK}
