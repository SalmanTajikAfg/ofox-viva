#!/usr/bin/env bash
#
# Download the known-good unofficial OrangeFox R11.1.1 Beta-Stable build for
# Redmi Note 11 Pro 4G (viva, Android 12/13) from SourceForge and verify MD5.
#
# The default MD5 values are taken from SourceForge's published file RSS
# metadata (https://sourceforge.net/projects/device-xiaomi-viva-orangefox/rss),
# which includes <media:hash algo="md5"> for each file, and were confirmed
# against a real download of OrangeFox-Unofficial-viva.img.
#
# If SourceForge ever replaces a file, use --expect-sha256 / --lenient rather
# than trusting a stale hash.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="$REPO_ROOT/prebuilts"
BASE_URL="https://downloads.sourceforge.net/project/device-xiaomi-viva-orangefox/OrangeFox-R11-1.1-viva-20072023-Beta-Stable"

DO_IMG=1
DO_ZIP=1
DO_TARBALL=0
VERIFY=1
LENIENT=0
EXPECT_SHA256=""

log() { printf '[fetch-prebuilt] %s\n' "$*"; }
warn() { printf '[fetch-prebuilt] WARNING: %s\n' "$*" >&2; }
die() { printf '[fetch-prebuilt] ERROR: %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<EOF
Usage: $(basename "${BASH_SOURCE[0]}") [options]

Options:
  --out DIR             Download destination (default: $OUT_DIR)
  --img-only            Only fetch OrangeFox-Unofficial-viva.img
  --zip-only            Only fetch OrangeFox-Unofficial-viva.zip
  --source-tarball      Also fetch the device-tree source tarball
  --expect-sha256 HASH  Verify a single selected file against this SHA-256
                        instead of the published MD5
  --lenient             On hash mismatch, keep the file with a warning and
                        record its computed hashes instead of failing
  --skip-checksum       Skip hash verification (not recommended)
  -h, --help            Show this help.

Computed SHA-256 values are recorded in <out>/SHA256SUMS.

Note: this is an UNOFFICIAL R11.1.1 Android 12/13 build. Back up your data
before flashing. On viva, flash the .img to boot and install the .zip in
recovery to patch both A/B slots.
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --out)
            [ "$#" -ge 2 ] || die "--out requires a directory"
            OUT_DIR="$2"
            shift
            ;;
        --img-only) DO_ZIP=0 ;;
        --zip-only) DO_IMG=0 ;;
        --source-tarball) DO_TARBALL=1 ;;
        --expect-sha256)
            [ "$#" -ge 2 ] || die "--expect-sha256 requires a hex digest"
            EXPECT_SHA256="$2"
            shift
            ;;
        --lenient) LENIENT=1 ;;
        --skip-checksum) VERIFY=0 ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown option: $1" ;;
    esac
    shift
done

md5_of() {
    if command -v md5sum >/dev/null 2>&1; then
        md5sum "$1" | cut -d' ' -f1
    elif command -v md5 >/dev/null 2>&1; then
        md5 -q "$1"
    else
        die "Neither md5sum nor md5 is available; install coreutils or use --skip-checksum."
    fi
}

sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | cut -d' ' -f1
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | cut -d' ' -f1
    else
        warn "Neither sha256sum nor shasum is available; cannot record SHA-256."
        printf 'unavailable'
    fi
}

record_hash() {
    local name="$1" sha="$2" md5="$3"
    mkdir -p "$OUT_DIR"
    printf '%s  %s  # md5=%s\n' "$sha" "$name" "$md5" >> "$OUT_DIR/SHA256SUMS"
}

download_file() {
    local name="$1" expected_md5="$2"
    local dest="$OUT_DIR/$name"
    local tmp="$dest.part"
    local actual_md5 actual_sha expected actual alg

    if [ -n "$EXPECT_SHA256" ]; then
        alg="SHA-256"
        expected="$EXPECT_SHA256"
    else
        alg="MD5"
        expected="$expected_md5"
    fi

    if [ -f "$dest" ]; then
        if [ "$VERIFY" -eq 0 ]; then
            log "Already present (checksum skipped): $dest"
            return 0
        fi
        if [ "$alg" = "MD5" ]; then
            actual="$(md5_of "$dest")"
        else
            actual="$(sha256_of "$dest")"
        fi
        if [ "$actual" = "$expected" ]; then
            log "Already present and valid: $dest"
            return 0
        fi
        log "Existing $dest has wrong $alg; re-downloading."
    fi

    mkdir -p "$OUT_DIR"
    log "Downloading $name ..."
    if command -v curl >/dev/null 2>&1; then
        curl -fL --retry 3 --connect-timeout 30 -o "$tmp" "$BASE_URL/$name"
    elif command -v wget >/dev/null 2>&1; then
        wget --tries=3 --timeout=30 -O "$tmp" "$BASE_URL/$name"
    else
        die "Neither curl nor wget is available."
    fi

    actual_md5="$(md5_of "$tmp")"
    actual_sha="$(sha256_of "$tmp")"

    if [ "$VERIFY" -eq 1 ]; then
        if [ "$alg" = "MD5" ]; then
            actual="$actual_md5"
        else
            actual="$actual_sha"
        fi
        if [ "$actual" != "$expected" ]; then
            if [ "$LENIENT" -eq 1 ]; then
                warn "$alg mismatch for $name: expected $expected, got $actual"
                warn "Keeping file anyway (--lenient); verify it manually before flashing."
            else
                rm -f "$tmp"
                die "$alg mismatch for $name: expected $expected, got $actual (SHA-256=$actual_sha). Retry, use --expect-sha256, or --lenient."
            fi
        else
            log "$alg OK: $actual"
        fi
    fi

    mv -f "$tmp" "$dest"
    record_hash "$name" "$actual_sha" "$actual_md5"
    log "Recorded SHA-256 in $OUT_DIR/SHA256SUMS"
    log "Saved: $dest"
}

if [ -n "$EXPECT_SHA256" ]; then
    selected=$((DO_IMG + DO_ZIP + DO_TARBALL))
    [ "$selected" -eq 1 ] || die "--expect-sha256 requires exactly one file (use --img-only or --zip-only)."
fi

mkdir -p "$OUT_DIR"
: > "$OUT_DIR/SHA256SUMS"

if [ "$DO_IMG" -eq 1 ]; then
    download_file "OrangeFox-Unofficial-viva.img" "71e61749eba38a568e70e9806b0e8423"
fi
if [ "$DO_ZIP" -eq 1 ]; then
    download_file "OrangeFox-Unofficial-viva.zip" "dd34b7871acd532d2538ed8182cac162"
fi
if [ "$DO_TARBALL" -eq 1 ]; then
    download_file "OrangeFox-viva-20072023-Beta-Stable.tar.gz" "b31205a7c461fd19d159d71fe02f6bdb"
fi

log "Done. Flash reminder: fastboot flash boot OrangeFox-Unofficial-viva.img"
log "Then install OrangeFox-Unofficial-viva.zip inside recovery to patch both slots."
