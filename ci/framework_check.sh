#!/usr/bin/env bash
# FW-01, FW-03 (unexpected forms), FW-05, FW-06 and FW-08 of ADR-0011: checks
# that need their own run of the engine. The others are tests/checks/test_framework.gd.
set -uo pipefail
cd "$(dirname "$0")/.."
source ci/lib.sh
mkdir -p "$OUT_DIR/framework"
failures=0

# expect <name> <exit code> <prefix> [engine arguments...]
expect() {
	local name="$1" want="$2" prefix="$3"
	shift 3
	local junit="$OUT_DIR/framework/$prefix.xml" log="$OUT_DIR/framework/$prefix.log"
	run_tests "$prefix" "$PWD/$junit" "$@" >"$log" 2>&1
	local got=$?
	if [[ "$got" == "$want" && -f "$junit" ]]; then
		echo "PASS $name: exit code $got, JUnit file written"
	elif [[ "$got" == "$want" && "$want" != 0 && "$prefix" == fixture_fw06* ]]; then
		echo "PASS $name: exit code $got"
	else
		echo "FAIL $name: exit code $got (wanted $want), JUnit file $([[ -f $junit ]] && echo present || echo missing); see $log"
		failures=$((failures + 1))
	fi
}

expect "FW-01 passing test" 0 fixture_fw01_pass --fixed-fps 60
expect "FW-01 failing test" 1 fixture_fw01_fail --fixed-fps 60
expect "FW-03 push_error" 1 fixture_fw03_push_error --fixed-fps 60
expect "FW-03 engine error" 1 fixture_fw03_engine_error --fixed-fps 60
expect "FW-03 failed assert" 1 fixture_fw03_assert --fixed-fps 60
expect "FW-05 lost node" 1 fixture_fw05_orphan --fixed-fps 60

# FW-06: a test script with a syntax error. Written here so that it never sits
# in the repository, where the import would report it.
bad=tests/checks/fixtures/fixture_fw06_syntax.gd
printf 'extends GutTest\n\nfunc test_x() -> void\n\tassert_true(true)\n' >"$bad"
expect "FW-06 syntax error" 1 fixture_fw06 --fixed-fps 60
rm -f "$bad" "$bad.uid"

# FW-08: the framework tests give the same results with and without --fixed-fps 60.
summary() { grep -o '<testsuites [^>]*>' "$1" | grep -oE '(tests|failures|skipped)="[0-9]+"' | tr '\n' ' '; }
a="$OUT_DIR/framework/fw08_fixed.xml" b="$OUT_DIR/framework/fw08_free.xml"
run_tests test_framework "$PWD/$a" --fixed-fps 60 >"$OUT_DIR/framework/fw08_fixed.log" 2>&1
code_a=$?
run_tests test_framework "$PWD/$b" >"$OUT_DIR/framework/fw08_free.log" 2>&1
code_b=$?
if [[ $code_a == 0 && $code_b == 0 && -f $a && -f $b && "$(summary "$a")" == "$(summary "$b")" ]]; then
	echo "PASS FW-08 same results: $(summary "$a")"
else
	echo "FAIL FW-08: exit codes $code_a and $code_b; $(summary "$a" 2>/dev/null) / $(summary "$b" 2>/dev/null)"
	failures=$((failures + 1))
fi

exit $((failures > 0))
