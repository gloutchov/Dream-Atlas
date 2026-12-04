#!/bin/bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd -P)"
cd "$project_root"

swift build --configuration release >&2
binary_dir="$(swift build --configuration release --show-bin-path)"
artifact_root="${TMPDIR:-/private/tmp}"
bundle_dir="$(mktemp -d "${artifact_root%/}/dream-atlas.XXXXXX")"
app_path="$bundle_dir/Dream Atlas.app"

mkdir -p "$app_path/Contents/MacOS" "$app_path/Contents/Resources"
install -m 755 "$binary_dir/DreamAtlas" "$app_path/Contents/MacOS/DreamAtlas"
install -m 644 config/Info.plist "$app_path/Contents/Info.plist"
install -m 644 config/app.config.json "$app_path/Contents/Resources/app.config.json"
/usr/bin/plutil -insert CFBundleShortVersionString -string "$(cat VERSION)" "$app_path/Contents/Info.plist"
/usr/bin/codesign --force --sign - "$app_path" >&2
/usr/bin/codesign --verify --strict "$app_path"

printf '%s\n' "$app_path"
