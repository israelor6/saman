#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
version=2.10.1
checksum=1a856d2a9edb8e628de88121d7be04cf0e2167f8641650b78fca00b14244cf27
cache="$root/build/dependencies"
destination="$cache/Sparkle-$version-$checksum"

if [[ ! -d "$destination" ]]; then
    mkdir -p "$cache"
    staging="$(mktemp -d "$cache/.sparkle.XXXXXX")"
    trap 'rm -rf "$staging"' EXIT
    archive="Sparkle-$version.tar.xz"
    curl --fail --silent --show-error --location --retry 2 \
        --output "$staging/$archive" \
        "https://github.com/sparkle-project/Sparkle/releases/download/$version/$archive"
    (cd "$staging" && printf '%s  %s\n' "$checksum" "$archive" | shasum -a 256 --check --status)
    mkdir "$staging/${destination##*/}"
    tar -xJf "$staging/$archive" -C "$staging/${destination##*/}"
    # An overlapping build may already have published the same verified distribution.
    mv -n "$staging/${destination##*/}" "$cache" 2>/dev/null || [[ -d "$destination" ]]
fi

printf '%s\n' "$destination"
