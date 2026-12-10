#!/bin/bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd -P)"
cd "$project_root"

review=false
if [[ $# -eq 1 && "$1" == "--review" ]]; then
    review=true
elif [[ $# -ne 0 ]]; then
    printf 'Usage: %s [--review]\n' "$0" >&2
    exit 64
fi

swift build --configuration release >&2
binary_dir="$(swift build --configuration release --show-bin-path)"
artifact_root="${TMPDIR:-/private/tmp}"
bundle_dir="$(mktemp -d "${artifact_root%/}/dream-atlas.XXXXXX")"
name="Dream Atlas"
if "$review"; then
    name="Dream Atlas Review"
fi
app_path="$bundle_dir/$name.app"

mkdir -p "$app_path/Contents/MacOS" "$app_path/Contents/Resources"
install -m 755 "$binary_dir/DreamAtlas" "$app_path/Contents/MacOS/DreamAtlas"
install -m 644 config/Info.plist "$app_path/Contents/Info.plist"
install -m 644 config/app.config.json "$app_path/Contents/Resources/app.config.json"
install -m 644 "assets/Dream Atlas.png" "$app_path/Contents/Resources/Dream Atlas.png"
install -m 644 assets/DreamAtlas.icns "$app_path/Contents/Resources/DreamAtlas.icns"
install -m 644 ThirdParty/libwebp/COPYING "$app_path/Contents/Resources/libwebp-COPYING.txt"
install -m 644 ThirdParty/libwebp/PATENTS "$app_path/Contents/Resources/libwebp-PATENTS.txt"
/usr/bin/plutil -insert CFBundleShortVersionString -string "$(cat VERSION)" "$app_path/Contents/Info.plist"
if "$review"; then
    /usr/bin/plutil -replace CFBundleIdentifier -string org.dreamatlas.app.review "$app_path/Contents/Info.plist"
    /usr/bin/plutil -replace CFBundleName -string "$name" "$app_path/Contents/Info.plist"
    /usr/bin/codesign --force --sign - --entitlements config/review.entitlements "$app_path" >&2
else
    /usr/bin/codesign --force --sign - "$app_path" >&2
fi
/usr/bin/codesign --verify --strict "$app_path"

printf '%s\n' "$app_path"
