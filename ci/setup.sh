#!/usr/bin/env bash
# Downloads the tools of versions.env into the cache, compares checksums and
# prints versions (docs/development/workflow.md). Run once, and after each
# change of versions.env. Use --templates to add the Android export templates
# and bundletool, which ci/package.sh needs.
set -euo pipefail
cd "$(dirname "$0")/.."
source ci/lib.sh

with_templates=false
[[ "${1:-}" == "--templates" ]] && with_templates=true

fetch() { # fetch <url> <file> <sha512>
	if [[ ! -f "$2" ]] || ! echo "$3  $2" | sha512sum --check --status; then
		curl --fail --location --silent --show-error --output "$2" "$1"
	fi
	echo "$3  $2" | sha512sum --check --status || {
		echo "Checksum of $2 differs from versions.env" >&2
		rm -f "$2"
		exit 1
	}
}

godot_dir="$CACHE_DIR/godot-$GODOT_VERSION"
mkdir -p "$godot_dir"
fetch "$GODOT_URL" "$godot_dir/godot.zip" "$GODOT_SHA512"
[[ -x "$GODOT" ]] || unzip -q -o "$godot_dir/godot.zip" -d "$godot_dir"

if $with_templates; then
	templates="$HOME/.local/share/godot/export_templates/${GODOT_VERSION/-/.}"
	fetch "$GODOT_TEMPLATES_URL" "$godot_dir/templates.tpz" "$GODOT_TEMPLATES_SHA512"
	if [[ ! -f "$templates/version.txt" ]]; then
		mkdir -p "$templates"
		unzip -q -o "$godot_dir/templates.tpz" -d "$godot_dir/templates"
		cp -r "$godot_dir/templates/templates/." "$templates/"
	fi
	if [[ ! -f "$BUNDLETOOL" ]] || ! echo "$BUNDLETOOL_SHA256  $BUNDLETOOL" | sha256sum --check --status; then
		mkdir -p "$(dirname "$BUNDLETOOL")"
		curl --fail --location --silent --show-error --output "$BUNDLETOOL" "$BUNDLETOOL_URL"
	fi
	echo "$BUNDLETOOL_SHA256  $BUNDLETOOL" | sha256sum --check --status || {
		echo "Checksum of $BUNDLETOOL differs from versions.env" >&2
		rm -f "$BUNDLETOOL"
		exit 1
	}
	echo "bundletool $BUNDLETOOL_VERSION"
fi

venv="$CACHE_DIR/gdtoolkit-$GDTOOLKIT_VERSION"
if [[ ! -x "$GDFORMAT" ]]; then
	python3 -m venv "$venv"
	"$venv/bin/pip" install --quiet --require-hashes -r ci/gdtoolkit-requirements.txt
fi

echo "Godot     $("$GODOT" --version)"
echo "gdtoolkit $("$GDFORMAT" --version)"
echo "GUT       $(grep -m1 '^version' addons/gut/plugin.cfg)"
