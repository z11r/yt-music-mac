#!/bin/bash
set -euo pipefail

usage() {
  echo "Usage: Scripts/package-dmg.sh APP OUTPUT_DIRECTORY --preview | --notarize DEVELOPER_ID KEYCHAIN_PROFILE" >&2
}
[[ $# -ge 3 ]] || { usage; exit 2; }
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
app="$1"
out="$2"
mode="$3"
identity=""
profile=""
case "$mode" in
  --preview) [[ $# -eq 3 ]] || { usage; exit 2; } ;;
  --notarize)
    [[ $# -eq 5 && "$4" == "Developer ID Application: "* && -n "$5" ]] || { usage; exit 2; }
    identity="$4"
    profile="$5"
    ;;
  *) usage; exit 2 ;;
esac
[[ -d "$app" && "$(basename "$app")" == 'YT Music for Mac.app' ]] || { echo "Select the release app." >&2; exit 1; }
"$script_dir/check-app.sh" "$app" --configuration release --universal >&2
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")"
build="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$app/Contents/Info.plist")"
[[ "$version" =~ ^[0-9]+(\.[0-9]+){0,2}$ && "$build" =~ ^[0-9]+$ ]] || { echo "Invalid bundle version." >&2; exit 1; }
name="YT-Music-for-Mac-$version-$build-universal"
if [[ "$mode" == --preview ]]; then name+="-preview"; fi

mkdir -p "$out"
out="$(cd "$out" && pwd -P)"
# Publish the completed image and checksum together with one same-volume rename.
work="$(mktemp -d "$out/.package.XXXXXX")"
mount="$work/mount"
cleanup() {
  if /sbin/mount | /usr/bin/grep -Fq " on $mount ("; then
    /usr/bin/hdiutil detach "$mount" >&2 || { echo "Eject $mount before removing $work." >&2; return; }
  fi
  rm -rf "$work"
}
trap cleanup EXIT
stage="$work/volume"
delivery="$work/delivery"
mkdir "$stage" "$delivery" "$mount"
bundle="$stage/YT Music for Mac.app"
/usr/bin/ditto "$app" "$bundle"
python3 - "$bundle" "$script_dir/.." <<'PY'
import sys
from pathlib import Path

bundle, checkout = map(Path, sys.argv[1:])
prefixes = [str(path.resolve()).encode() + b"/" for path in (checkout, Path.home()) if path.resolve() != Path("/")]
for file in bundle.rglob("*"):
    if file.is_file() and not file.is_symlink():
        data = file.read_bytes()
        if any(prefix in data for prefix in prefixes):
            sys.exit(f"Local build path in {file.relative_to(bundle)}")
PY
ln -s /Applications "$stage/Applications"
image="$delivery/$name.dmg"

if [[ "$mode" == --notarize ]]; then
  while IFS= read -r -d '' library; do
    /usr/bin/codesign --force --sign "$identity" --timestamp --options runtime "$library" >&2
  done < <(find "$bundle/Contents/Frameworks" -type f -name '*.dylib' -print0)
  /usr/bin/codesign --force --sign "$identity" --timestamp --options runtime "$bundle" >&2
fi
/usr/bin/hdiutil create -fs HFS+ -format UDZO -volname 'YT Music for Mac' -srcfolder "$stage" "$image" >&2

if [[ "$mode" == --notarize ]]; then
  /usr/bin/codesign --sign "$identity" --timestamp "$image" >&2
  "$script_dir/with-xcode.sh" xcrun notarytool submit "$image" --keychain-profile "$profile" \
    --wait --output-format json > "$work/notary.json"
  python3 - "$work/notary.json" <<'PY'
import json, sys
with open(sys.argv[1]) as result:
    submission = json.load(result)
print(f"Notarization {submission['id']}: {submission['status']}", file=sys.stderr)
if submission['status'] != 'Accepted':
    sys.exit('Retrieve the notary log with the submission ID.')
PY
  "$script_dir/with-xcode.sh" xcrun stapler staple "$image" >&2
  "$script_dir/with-xcode.sh" xcrun stapler validate "$image" >&2
  /usr/sbin/spctl --assess --type open --context context:primary-signature --verbose=2 "$image" >&2
fi

/usr/bin/hdiutil verify "$image" >&2
/usr/bin/hdiutil attach "$image" -mountpoint "$mount" -readonly -nobrowse >&2
[[ "$(readlink "$mount/Applications")" == /Applications ]]
"$script_dir/check-app.sh" "$mount/YT Music for Mac.app" --configuration release --universal --smoke-test >&2
if [[ "$mode" == --notarize ]]; then
  /usr/sbin/spctl --assess --type execute --verbose=2 "$mount/YT Music for Mac.app" >&2
fi
/usr/bin/hdiutil detach "$mount" >&2
(cd "$delivery" && /usr/bin/shasum -a 256 "$name.dmg" > "$name.dmg.sha256")
# A unique destination avoids replacing a previous release or a concurrent build.
result="$(mktemp -d "$out/$name.XXXXXX")"
python3 -c 'import os, sys; os.replace(sys.argv[1], sys.argv[2])' "$delivery" "$result"
printf '%s\n' "$result/$name.dmg"
