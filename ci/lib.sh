#!/usr/bin/env bash
# Shared helpers of the ci/ scripts. Sourced, never run.

CACHE_DIR="${RETRO_CI_CACHE:-$HOME/.cache/retro-ci}"
# shellcheck source=versions.env
source "$(dirname "${BASH_SOURCE[0]}")/versions.env"
GODOT="$CACHE_DIR/godot-$GODOT_VERSION/Godot_v${GODOT_VERSION}_linux.x86_64"
GDFORMAT="$CACHE_DIR/gdtoolkit-$GDTOOLKIT_VERSION/bin/gdformat"
GDLINT="$CACHE_DIR/gdtoolkit-$GDTOOLKIT_VERSION/bin/gdlint"
BUNDLETOOL="$CACHE_DIR/bundletool-$BUNDLETOOL_VERSION/bundletool.jar"
OUT_DIR="${RETRO_CI_OUT:-build/ci}"
ENGINE_TIMEOUT="${RETRO_CI_ENGINE_TIMEOUT:-600}"

# run_tests <prefix> <junit file> [extra engine arguments...]
# Runs GUT with the project configuration. A run has passed only if the exit
# code is 0 and the JUnit file exists (docs/testing/strategy.md).
run_tests() {
	local prefix="$1" junit="$2"
	shift 2
	rm -f "$junit"
	TEST_PREFIX="$prefix" timeout "$ENGINE_TIMEOUT" "$GODOT" --headless --path . "$@" \
		-s addons/gut/gut_cmdln.gd -gconfig=res://tests/gut_config.json \
		-gprefix="$prefix" -gexit -gjunit_xml_file="$junit"
}
