#!/bin/bash
set -euo pipefail

if [[ $# -ne 0 ]]; then
    printf 'Usage: %s\n' "$0" >&2
    exit 64
fi

project_root="$(cd "$(dirname "$0")/.." && pwd -P)"
artifact_root="$(cd "${TMPDIR:-/private/tmp}" && pwd -P)"
staging="$(mktemp -d "${artifact_root%/}/dream-atlas-package.XXXXXX")"
trap 'rm -rf -- "$staging"' EXIT

app="$(TMPDIR="$staging" bash "$project_root/scripts/build-app.sh")"
version="$(cat "$project_root/VERSION")"
arch="$(/usr/bin/lipo -archs "$app/Contents/MacOS/DreamAtlas")"
case "$arch" in
    arm64|x86_64) ;;
    'arm64 x86_64'|'x86_64 arm64') arch=universal ;;
    *) printf 'Unsupported package architecture: %s\n' "$arch" >&2; exit 1 ;;
esac
filename="Dream-Atlas-v$version-macos-$arch"

volume="$staging/volume"
artifacts="$staging/artifacts"
mkdir "$volume" "$artifacts"
# Keep Finder attributes and resource forks out of the signed app on the disk image.
/usr/bin/ditto --norsrc --noextattr --noqtn "$app" "$volume/Dream Atlas.app"
/usr/bin/codesign --verify --strict "$volume/Dream Atlas.app"
ln -s /Applications "$volume/Applications"

cd "$artifacts"
/usr/bin/ditto -c -k --norsrc --noextattr --noqtn --keepParent "$volume/Dream Atlas.app" "$filename.zip"
# HFS+ stores the hidden flag as FinderInfo, which invalidates strict signature checks.
/usr/bin/chflags -R nohidden "$volume/Dream Atlas.app"
/usr/bin/hdiutil create -quiet -volname "Dream Atlas" -fs HFS+ -format UDZO -srcfolder "$volume" "$filename.dmg"
/usr/bin/unzip -tq "$filename.zip" >&2
/usr/bin/hdiutil verify -quiet "$filename.dmg"
/usr/bin/shasum -a 256 "$filename.zip" "$filename.dmg" > SHA256SUMS.txt
/usr/bin/shasum -a 256 -c SHA256SUMS.txt >&2

destination="$(mktemp -d "${artifact_root%/}/dream-atlas-release.XXXXXX")"
mv "$filename.zip" "$filename.dmg" SHA256SUMS.txt "$destination/"
printf '%s\n' "$destination"
