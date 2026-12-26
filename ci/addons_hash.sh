#!/usr/bin/env bash
# Prints the hash of a folder of third-party code, as addons/VERSIONS.md records it.
set -euo pipefail
cd "$1"
find . -type f | LC_ALL=C sort | while read -r f; do sha256sum "$f"; done | sha256sum | cut -d' ' -f1
