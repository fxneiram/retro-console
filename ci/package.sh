#!/usr/bin/env bash
# Exports and examines one Android package (docs/development/workflow.md#package).
#
#   ci/package.sh <dev | device_tests | release_check | closed_test | store>
#
# Needs JAVA_HOME (Java 17) and ANDROID_HOME (platform 36, build tools 36.1.0,
# NDK 29.0.14206865). Writes the package, its .sha256 and its .txt to build/package/.
# dev and device_tests use the editor's debug key; release_check uses the same key
# as its release key, so it is never uploaded. closed_test and store ask for the
# upload key and its password and give them only to the engine
# (docs/android/release-process.md#no-secret-in-the-repository).
set -uo pipefail
cd "$(dirname "$0")/.."
source ci/lib.sh

preset="${1:-}"
case "$preset" in
dev | device_tests) mode=debug ext=apk ;;
release_check) mode=release ext=apk ;;
closed_test | store) mode=release ext=aab ;;
*)
	echo "Usage: ci/package.sh <dev | device_tests | release_check | closed_test | store>" >&2
	exit 2
	;;
esac

die() { echo "ci/package.sh: $*" >&2; exit 1; }

# 1. A clean copy of a commit; for a tag, its name equals v and the version.
[[ -z "$(git status --porcelain)" ]] || die "the working copy has changes"
version_name="$(sed -nE 's/^config\/version="([^"]+)"$/\1/p' project.godot)"
version_code="$(sed -nE 's/^version\/code=([0-9]+)$/\1/p' export_presets.cfg | sort -u)"
[[ -n "$version_name" ]] || die "no application/config/version in project.godot"
[[ "$version_code" =~ ^[0-9]+$ ]] || die "version/code is not one number in all presets"
tag="$(git tag --points-at HEAD --list 'v*' | head -n 1)"
if [[ -n "$tag" && "$tag" != "v$version_name" ]]; then
	die "tag $tag differs from the version $version_name"
fi
if [[ "$ext" == aab && -z "$tag" ]]; then
	die "a bundle is built only from a tag (docs/android/release-process.md#versions)"
fi
commit="$(git rev-parse --short=7 HEAD)"

# 2. Tools.
ci/setup.sh --templates || die "setup failed"
[[ -n "${JAVA_HOME:-}" && -x "$JAVA_HOME/bin/java" ]] || die "JAVA_HOME is not set"
[[ -n "${ANDROID_HOME:-}" && -d "$ANDROID_HOME" ]] || die "ANDROID_HOME is not set"
export PATH="$JAVA_HOME/bin:$PATH"
"$JAVA_HOME/bin/java" -version 2>&1 | head -n 1 | grep -q '"17\.' || die "Java 17 is needed"
if [[ "$ext" == aab ]]; then
	[[ -n "${UPLOAD_CERT_SHA256:-}" ]] || die "UPLOAD_CERT_SHA256 is empty in ci/versions.env"
	export BUNDLETOOL
fi

# The engine copies the key into android/; it is deleted at the end, also after a failure.
cleanup() {
	if [[ -x android/build/gradlew ]]; then
		(cd android/build && ./gradlew --stop >/dev/null 2>&1)
	fi
	rm -rf android/
}
trap cleanup EXIT

# 3. A new Gradle project and an import as in the checks.
rm -rf android/
mkdir -p "$OUT_DIR"
timeout "$ENGINE_TIMEOUT" "$GODOT" --headless --path . --import >/dev/null 2>&1
timeout "$ENGINE_TIMEOUT" "$GODOT" --headless --path . --import >"$OUT_DIR/package-import.log" 2>&1
if grep -qE 'ERROR|Parse Error' "$OUT_DIR/package-import.log"; then
	cat "$OUT_DIR/package-import.log"
	die "the import printed an error"
fi

# 4. The key and the export.
out_dir="build/package"
mkdir -p "$out_dir"
name="faxavi-retro_${version_name}_${version_code}_${preset//_/-}_${commit}.${ext}"
file="$out_dir/$name"
rm -f "$file" "$file.sha256" "$file.txt"
debug_keystore="$HOME/.local/share/godot/keystores/debug.keystore"
if [[ "$preset" == release_check || "$mode" == debug ]] && [[ ! -f "$debug_keystore" ]]; then
	# The editor normally creates it; the values are the engine's defaults.
	mkdir -p "$(dirname "$debug_keystore")"
	keytool -genkeypair -keystore "$debug_keystore" -alias androiddebugkey -storepass android \
		-keypass android -keyalg RSA -keysize 2048 -validity 10950 \
		-dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1 || die "keytool failed"
fi
export_args=(--headless --path . --install-android-build-template "--export-$mode" "$preset" "$file")
case "$preset" in
release_check)
	GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$debug_keystore" \
		GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey \
		GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android \
		timeout 2400 "$GODOT" "${export_args[@]}"
	;;
closed_test | store)
	read -r -p "Upload key file: " key_file
	[[ -f "$key_file" ]] || die "no such file"
	read -r -s -p "Password: " key_password
	echo
	GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$key_file" \
		GODOT_ANDROID_KEYSTORE_RELEASE_USER=upload \
		GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$key_password" \
		timeout 2400 "$GODOT" "${export_args[@]}"
	unset key_password
	;;
*)
	GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$debug_keystore" \
		GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey \
		GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android \
		timeout 2400 "$GODOT" "${export_args[@]}"
	;;
esac
[[ -f "$file" ]] || die "the engine wrote no package"

# 5. Examination.
{
	echo "# $name"
	echo
	echo "Commit:  $(git rev-parse HEAD)"
	echo "Preset:  $preset ($mode)"
	echo "Runner:  ${ImageOS:-local} ${ImageVersion:-}"
	echo "Size:    $(stat -c %s "$file") bytes"
	echo
	echo "## ci/versions.env"
	cat ci/versions.env
	echo
} >"$file.txt"
failed=0
python3 -I ci/examine_package.py "$file" "$preset" "$file.txt" || failed=1
if [[ "$ext" == aab ]]; then
	if jarsigner -verify "$file" >/dev/null 2>&1; then
		echo "passed  RV-19 signature verifies"
	else
		echo "FAILED  RV-19 signature verifies"
		failed=1
	fi
	cert="$(keytool -printcert -jarfile "$file" | sed -nE 's/^\s*SHA256: //p' | tr -d ':' |
		tr 'A-F' 'a-f' | head -n 1)"
	expected="$(echo "$UPLOAD_CERT_SHA256" | tr -d ':' | tr 'A-F' 'a-f')"
	if [[ "$cert" == "$expected" ]]; then
		echo "passed  RV-19 signed with the upload key"
	else
		echo "FAILED  RV-19 signed with the upload key"
		failed=1
	fi
fi

# 6. Checksum.
(cd "$out_dir" && sha256sum "$name" >"$name.sha256")
echo
echo "$file"
cat "$file.sha256"
exit "$failed"
