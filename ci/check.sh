#!/usr/bin/env bash
# The checks of docs/development/workflow.md#checks, the same on a computer and
# on GitHub. Every step runs even if an earlier one failed, except after step 2.
set -uo pipefail
cd "$(dirname "$0")/.."
source ci/lib.sh
mkdir -p "$OUT_DIR"
failed=()

step() { echo; echo "=== $*"; }
fail() { failed+=("$1"); echo "FAILED: $1"; }

# 1. Format and lint: every .gd outside addons/, and addons/app_export/.
step "1 format and lint"
mapfile -t scripts < <(find . -name '*.gd' -not -path './.godot/*' -not -path './addons/*' \
	-not -path './build/*' | sort; find ./addons/app_export -name '*.gd' 2>/dev/null | sort)
if ((${#scripts[@]})); then
	"$GDFORMAT" --check "${scripts[@]}" || fail "1 gdformat"
	# gdlint reads the gdlintrc of the working directory or a parent, so it runs in ci/.
	(cd ci && "$GDLINT" "${scripts[@]/#./..}") || fail "1 gdlint"
fi

# 2. Import twice; the second run must print no error. The exit code proves nothing.
step "2 import"
timeout "$ENGINE_TIMEOUT" "$GODOT" --headless --path . --import >"$OUT_DIR/import1.log" 2>&1
timeout "$ENGINE_TIMEOUT" "$GODOT" --headless --path . --import >"$OUT_DIR/import2.log" 2>&1
if grep -qE 'ERROR|SCRIPT ERROR|Parse Error' "$OUT_DIR/import2.log"; then
	grep -E 'ERROR|Parse Error' "$OUT_DIR/import2.log"
	fail "2 import"
	echo; echo "Stopped after step 2."; exit 1
fi

# tests <step> <prefix> [engine arguments...]: skipped while no file has the prefix.
tests() {
	local name="$1" prefix="$2"
	shift 2
	if [[ -z "$(find tests -name "${prefix}*.gd" -print -quit)" ]]; then
		echo "No ${prefix}*.gd file yet."
		return
	fi
	local junit="$PWD/$OUT_DIR/${name// /_}.xml"
	run_tests "$prefix" "$junit" "$@" >"$OUT_DIR/${name// /_}.log" 2>&1
	local code=$?
	tail -n 12 "$OUT_DIR/${name// /_}.log"
	[[ $code == 0 && -f "$junit" ]] || fail "$name (exit code $code)"
}

step "3 tests"
tests "3 tests" test_ --fixed-fps 60
step "3b framework checks"
ci/framework_check.sh || fail "3b framework checks"
step "4 replays at other rates"
# The engine consumes --fixed-fps, so the tests read the rate from FIXED_FPS.
FIXED_FPS=30 tests "4 rate 30" rate_ --fixed-fps 30
FIXED_FPS=7 tests "4 rate 7" rate_ --fixed-fps 7
step "5 tests in real time"
tests "5 real" real_

# 6. Export the project data with release_check and read its list (TC-CHK-19).
step "6 package list"
if [[ -f export_presets.cfg ]]; then
	timeout "$ENGINE_TIMEOUT" "$GODOT" --headless --path . --export-pack release_check \
		"$OUT_DIR/release_check.zip" >"$OUT_DIR/export.log" 2>&1 || fail "6 export"
else
	echo "No export_presets.cfg yet (#59)."
fi

echo
if ((${#failed[@]})); then
	printf 'Failed steps: %s\n' "${failed[*]}"
	exit 1
fi
echo "All checks passed."
