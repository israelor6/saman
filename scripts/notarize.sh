#!/bin/bash
set -euo pipefail

if [[ $# != 2 || "$1" != "Developer ID Application: "* || -z "$2" ]]; then
    echo 'Usage: scripts/notarize.sh "Developer ID Application: Name (TEAMID)" KEYCHAIN_PROFILE' >&2
    exit 2
fi
identity="$1"
profile="$2"

identities="$(security find-identity -v -p codesigning)"
if ! printf '%s\n' "$identities" | grep -F "\"$identity\"" >/dev/null; then
    echo "Install the Developer ID Application certificate and its private key in Keychain: $identity" >&2
    exit 1
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
output="$root/build/notarized"
mkdir -p "$output"
staging="$(mktemp -d "$output/.notarize.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
export SAMAN_BUILD_DIR="$staging"

"$root/scripts/build.sh"
bundle="$staging/Saman.app"
framework="$bundle/Contents/Frameworks/Sparkle.framework"
sparkle_version="$framework/Versions/Current"
for component in "$sparkle_version/Autoupdate" "$sparkle_version/Updater.app" "$sparkle_version"/XPCServices/*.xpc "$framework"; do
    codesign --force --options runtime --timestamp --sign "$identity" "$component"
done
codesign --force --options runtime --timestamp --sign "$identity" "$bundle"
codesign --verify --deep --strict "$bundle"
ditto -c -k --keepParent "$bundle" "$staging/submission.zip"

xcrun notarytool submit "$staging/submission.zip" --keychain-profile "$profile" \
    --wait --output-format json > "$staging/submission.json"
cat "$staging/submission.json"
status="$(plutil -extract status raw -o - "$staging/submission.json")"
if [[ "$status" != "Accepted" ]]; then
    submission_id="$(plutil -extract id raw -o - "$staging/submission.json")"
    printf 'Notarization status: %s\nInspect with: xcrun notarytool log %q --keychain-profile %q\n' \
        "$status" "$submission_id" "$profile" >&2
    exit 1
fi

xcrun stapler staple "$bundle"
"$root/scripts/package.sh" --notarized
mv "$staging/Saman-macOS.zip" "$staging/Saman-macOS.zip.sha256" "$output/"
printf '%s\n' "$output/Saman-macOS.zip" "$output/Saman-macOS.zip.sha256"
