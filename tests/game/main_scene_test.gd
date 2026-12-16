## 설정된 첫 장면이 열리는지 확인하는 예시 게임 테스트다. 새 규칙 테스트는 이 파일처럼 GameTest를 상속해 추가한다.
extends GameTest

func run(_tree: SceneTree) -> void:
	var path := str(GameConfig.value("app", "main_scene", GameConfig.DEFAULT_MAIN_SCENE))
	var scene := load(path) as PackedScene
	check(scene != null and scene.can_instantiate(), "Main scene loads: " + path)
	check(not path.begins_with("res://examples/"), "Main scene is not an example scene")
