#!/usr/bin/env bash
# 프로젝트 import, 첫 장면 진입, 저장·초기화 실패 복구, 통합 회귀, Steam Adapter 대역 검사와 게임 규칙 테스트를 검사한다.
# 사용법: tools/validate.sh [--gui]            (PATH의 godot 사용)
#         GODOT=/path/to/Godot tools/validate.sh [--gui]
# 로그는 build/validation_logs/에 남는다. Godot은 스크립트 오류 뒤에도 exit 0일 수 있어 로그도 검사한다.
set -uo pipefail
cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"
LOG_DIR="${LOG_DIR:-build/validation_logs}"
RUN_GUI=0
if [ "$#" -gt 1 ]; then
	echo "Usage: $0 [--gui]"
	exit 2
fi
case "${1:-}" in
	"") ;;
	--gui) RUN_GUI=1 ;;
	*) echo "Usage: $0 [--gui]"; exit 2 ;;
esac
if [ ! -f .godot-version ]; then
	echo "FAIL: .godot-version is missing."
	exit 1
fi
EXPECTED_VERSION="$(tr -d '[:space:]' < .godot-version)"
if [ -z "$EXPECTED_VERSION" ]; then
	echo "FAIL: .godot-version is empty."
	exit 1
fi
ERROR_PATTERN='SCRIPT ERROR|Parse Error|ERROR:|leaked|still in use'
failures=0
mkdir -p "$LOG_DIR"

version="$("$GODOT" --version 2>/dev/null | head -n 1 || true)"
case "$version" in
	"$EXPECTED_VERSION".stable*) echo "Godot $version" ;;
	*) echo "FAIL: Godot $EXPECTED_VERSION is required (found: ${version:-none}). Set GODOT=/path/to/Godot."; exit 1 ;;
esac

# run_check <이름> <로그에 있어야 할 문구> <허용할 오류 패턴> <Godot 인수...>
run_check() {
	local name="$1" expected="$2" allowed="$3"
	shift 3
	local log="$LOG_DIR/$name.log"
	local code=0
	"$GODOT" --path . "$@" > "$log" 2>&1 || code=$?
	local problems=""
	[ "$code" -eq 0 ] || problems="$problems exit-code-$code;"
	if [ -n "$expected" ] && ! grep -qF -- "$expected" "$log"; then
		problems="$problems missing '$expected';"
	fi
	local unexpected
	unexpected="$({ grep -E "$ERROR_PATTERN" "$log" || true; } | { grep -vE "${allowed:-^$}" || true; })"
	[ -z "$unexpected" ] || problems="$problems unexpected errors;"
	if [ -z "$problems" ]; then
		local summary
		summary="$({ grep -oE 'INTEGRATION: .*|GAME_TESTS: .*|STEAM_ADAPTER: [0-9].*|BOOTSTRAP: .*|BOOTSTRAP_FAILURE: .*|MIGRATION_FAILURE: .*' "$log" || true; } | head -n 1)"
		echo "PASS $name $summary"
	else
		failures=$((failures + 1))
		echo "FAIL $name:$problems (log: $log)"
		[ -z "$unexpected" ] || echo "$unexpected" | head -n 20
	fi
}

check() {
	local name="$1" expected="$2" allowed="$3"
	shift 3
	run_check "$name" "$expected" "$allowed" --headless "$@"
}

check import "" "" --editor --import --quit
check bootstrap "BOOTSTRAP: entered " "" --main-loop BootstrapSmokeTest --quit-after 600
check migration-runtime-error "checks, 0 failures" "SCRIPT ERROR: Invalid call. Nonexistent function 'deliberate_migration_failure' in base 'Nil'" \
	--scene res://tests/integration.tscn -- --migration-runtime-error
check integration "checks, 0 failures" "" --scene res://tests/integration.tscn
check integration-disabled "checks, 0 failures" "" --scene res://tests/integration.tscn -- --disabled
check integration-native "checks, 0 failures" "" --scene res://tests/integration.tscn -- --native
# 게임 규칙 테스트(tests/game/*.gd, GameTest 상속)는 게임 설정과 초기화 훅으로 실행한다.
check game-tests "checks, 0 failures" "" --scene res://tests/game_tests.tscn
# GodotSteam 없이 Steam Adapter의 등록 조건과 콜백 연결을 대역으로 검사한다(실제 Steam은 검사하지 않음).
check steam-adapter "checks, 0 failures" "" --scene res://tests/steam_adapter.tscn
# 실패 주입 검사는 의도한 init 실패 로그만 허용한다.
check bootstrap-failure "entry_blocked=true message_shown=true" "Game init script failed" \
	--scene res://tests/bootstrap_failure.tscn
check bootstrap-runtime-error "entry_blocked=true message_shown=true" "Game init script failed|deliberate_init_failure" \
	--scene res://tests/bootstrap_failure.tscn -- --runtime-error
check bootstrap-scene-error "deferred=true message_shown=true" "Cannot open main scene: res://ui/theme/default_theme.tres" \
	--scene res://tests/bootstrap_failure.tscn -- --main-scene-error
if [ "$RUN_GUI" -eq 1 ]; then
	run_check gui-integration "checks, 0 failures" "" --audio-driver Dummy --scene res://tests/integration.tscn
fi

if [ "$failures" -ne 0 ]; then
	echo "VALIDATION: $failures check(s) failed"
	exit 1
fi
echo "VALIDATION: all checks passed"
