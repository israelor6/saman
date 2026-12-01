#!/bin/bash
set -euo pipefail

if [[ $# -lt 2 || $# -gt 3 || ! "$1" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Usage: scripts/appcast.sh vMAJOR.MINOR.PATCH PATH/TO/Saman-macOS.zip [RELEASE_NOTES.md]" >&2
    exit 2
fi

tag="$1"
archive="$2"
root="$(cd "$(dirname "$0")/.." && pwd)"
sparkle="$("$root/scripts/sparkle.sh")"
account=israelor6.saman
plist="$root/Resources/Info.plist"
public_key="$(plutil -extract SUPublicEDKey raw -o - "$plist")"
signing_key=(--account "$account")
if [[ -n "${SAMAN_SPARKLE_KEY_FILE:-}" ]]; then
    signing_key=(--ed-key-file "$SAMAN_SPARKLE_KEY_FILE")
fi

output="$(cd "$(dirname "$archive")" && pwd)"
staging="$(mktemp -d "$output/.appcast.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
cp "$archive" "$staging/Saman-macOS.zip"
if [[ $# == 3 ]]; then cp "$3" "$staging/Saman-macOS.md"; fi

bundle_info="$staging/bundle.plist"
unzip -p "$staging/Saman-macOS.zip" Saman.app/Contents/Info.plist > "$bundle_info"
version="$(plutil -extract CFBundleShortVersionString raw -o - "$bundle_info")"
if [[ "v$version" != "$tag" && "v$version.0" != "$tag" ]]; then
    echo "Release tag $tag does not match bundle version $version." >&2
    exit 1
fi
if [[ $(plutil -extract SUPublicEDKey raw -o - "$bundle_info") != "$public_key" ||
      $(plutil -extract SURequireSignedFeed raw -o - "$bundle_info") != true ]]; then
    echo "The release bundle must use the Saman public key and require a signed feed." >&2
    exit 1
fi

"$sparkle/bin/generate_appcast" "${signing_key[@]}" --maximum-deltas 0 --embed-release-notes \
    --download-url-prefix "https://github.com/israelor6/saman/releases/download/$tag/" \
    -o "$staging/appcast.xml" "$staging"
mv "$staging/appcast.xml" "$output/appcast.xml"
printf '%s\n' "$output/appcast.xml"
