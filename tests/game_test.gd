## 게임 규칙 테스트의 기반 클래스다. tests/game/의 스크립트가 상속하며 run()에서 check()로 결과를 남긴다.
class_name GameTest
extends RefCounted

var checks := 0
var failures: PackedStringArray = []

## 테스트 본문이다. 하위 클래스가 재정의하며 await를 써도 된다. tree로 장면을 붙이거나 프레임을 기다린다.
func run(_tree: SceneTree) -> void:
	pass

## 조건 하나를 기록한다. 실패하면 메시지가 검사 로그에 남는다.
func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
