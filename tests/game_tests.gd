## tests/game/의 GameTest를 임시 저장 경로에서 모두 실행하고 결과를 한 줄로 요약한다(tools/validate.sh가 호출).
extends Node

const TEST_DIRECTORY := "res://tests/game"

var _directory := "/tmp/godot-pc-game-tests-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(_directory)
	SaveManager.storage_path = _directory + "/saves/slot_1.json"
	Settings.storage_path = _directory + "/settings.cfg"
	InputManager.storage_path = _directory + "/input.cfg"
	_run.call_deferred()

func _run() -> void:
	var checks := 0
	var failures := 0
	var files := 0
	# 게임과 같은 순서로 초기화 훅과 App을 준비해 저장 schema·입력 action·스토어가 실제 설정을 따르게 한다.
	var init_path := str(GameConfig.value("app", "init_script", ""))
	var init_error: Error = preload("res://scenes/bootstrap.gd").run_init_script(init_path)
	if init_error != OK:
		print("FAIL: game init script %s (%s)" % [init_path, error_string(init_error)])
		failures += 1
	else:
		App.initialize()
		var names := Array(DirAccess.get_files_at(TEST_DIRECTORY)).filter(func(file_name: String): return file_name.ends_with(".gd"))
		names.sort()
		for file_name: String in names:
			var path := TEST_DIRECTORY.path_join(file_name)
			var script := load(path) as GDScript
			var test: Variant = script.new() if script != null and script.can_instantiate() else null
			if not test is GameTest:
				print("FAIL: %s does not extend GameTest" % path)
				failures += 1
				continue
			files += 1
			await test.run(get_tree())
			checks += test.checks
			failures += test.failures.size()
			for message in test.failures:
				print("FAIL: %s: %s" % [file_name, message])
	await get_tree().process_frame
	_cleanup(_directory)
	print("GAME_TESTS: %d files, %d checks, %d failures" % [files, checks, failures])
	get_tree().quit(0 if failures == 0 else 1)

func _cleanup(directory: String) -> void:
	var access := DirAccess.open(directory)
	if access == null:
		return
	for entry in access.get_files():
		DirAccess.remove_absolute(directory.path_join(entry))
	for entry in access.get_directories():
		_cleanup(directory.path_join(entry))
	DirAccess.remove_absolute(directory)
