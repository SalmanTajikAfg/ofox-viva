#!/usr/bin/env bash
#
# Build OrangeFox 12.1 recovery for Redmi Note 11 Pro 4G (viva, Android 13).
# Exports all OrangeFox flags in the shell (never in .mk files), installs the
# device tree into the synced source, fetches prebuilt kernel + vendor, and
# builds bootimage via lunch twrp_viva-eng.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEVICE="viva"
LUNCH_COMBO="twrp_viva-eng"
BUILD_TARGET="bootimage"
FOX_ROOT="${FOX_ROOT:-$REPO_ROOT/fox_12.1}"
JOBS="$(nproc --all)"
DO_CLEAN=0
FORCE_TREE=0
SKIP_FETCH=0
USE_CCACHE="${USE_CCACHE:-1}"

log() { printf '[build] %s\n' "$*"; }
die() { printf '[build] ERROR: %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<EOF
Usage: $(basename "${BASH_SOURCE[0]}") [options]

Options:
  --fox-root DIR   Synced OrangeFox source tree (default: $FOX_ROOT)
  --clean          Run 'make clean' before building
  --force-tree     Overwrite device/xiaomi/viva in the source tree
  --skip-fetch     Do not run device/xiaomi/viva/setup.sh
  -j N             Parallel jobs (default: $JOBS)
  -h, --help       Show this help.

Output: <fox-root>/out/target/product/viva/OrangeFox-unofficial-viva.{img,zip}
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --fox-root)
            [ "$#" -ge 2 ] || die "--fox-root requires a directory"
            FOX_ROOT="$2"
            shift
            ;;
        --clean) DO_CLEAN=1 ;;
        --force-tree) FORCE_TREE=1 ;;
        --skip-fetch) SKIP_FETCH=1 ;;
        -j)
            [ "$#" -ge 2 ] || die "-j requires a number"
            JOBS="$2"
            shift
            ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown option: $1" ;;
    esac
    shift
done

TOP="$FOX_ROOT"
if [ ! -f "$TOP/build/envsetup.sh" ]; then
    die "OrangeFox source not found at $TOP; run ./scripts/setup-build-env.sh first."
fi

# OrangeFox build variables MUST be exported in the shell / vendorsetup.sh.
export FOX_BUILD_DEVICE="viva"
export FOX_VIRTUAL_AB_DEVICE=1
export OF_DEFAULT_KEYMASTER_VERSION=4.1
export OF_USE_LZMA_COMPRESSION=1
export OF_FORCE_PREBUILT_KERNEL=1
export ALLOW_MISSING_DEPENDENCIES=true
export LC_ALL="C"
export USE_CCACHE
[ -n "${CCACHE_DIR:-}" ] || export CCACHE_DIR="$HOME/.ccache"

log "OrangeFox shell flags:"
log "  FOX_BUILD_DEVICE=$FOX_BUILD_DEVICE FOX_VIRTUAL_AB_DEVICE=$FOX_VIRTUAL_AB_DEVICE"
log "  OF_DEFAULT_KEYMASTER_VERSION=$OF_DEFAULT_KEYMASTER_VERSION"
log "  OF_USE_LZMA_COMPRESSION=$OF_USE_LZMA_COMPRESSION"
log "  OF_FORCE_PREBUILT_KERNEL=$OF_FORCE_PREBUILT_KERNEL"

DEVICE_DIR="$TOP/device/xiaomi/$DEVICE"
SRC_DEVICE_DIR="$REPO_ROOT/device/xiaomi/viva-recovery"

if [ ! -f "$DEVICE_DIR/BoardConfig.mk" ] || [ "$FORCE_TREE" -eq 1 ]; then
    [ -f "$SRC_DEVICE_DIR/BoardConfig.mk" ] || die "Device tree missing at $SRC_DEVICE_DIR"
    log "Installing device tree: $SRC_DEVICE_DIR -> $DEVICE_DIR"
    rm -rf "$DEVICE_DIR"
    mkdir -p "$(dirname "$DEVICE_DIR")"
    cp -a "$SRC_DEVICE_DIR" "$DEVICE_DIR"
    # Source our full FOX_/OF_ export set (vendorsetup.sh) with the device arg.
    # shellcheck source=/dev/null
    . "$DEVICE_DIR/vendorsetup.sh" "$DEVICE"
else
    log "Using existing device tree at $DEVICE_DIR"
    # shellcheck source=/dev/null
    . "$DEVICE_DIR/vendorsetup.sh" "$DEVICE"
fi

if [ "$SKIP_FETCH" -eq 0 ] && [ -f "$DEVICE_DIR/setup.sh" ]; then
    log "Fetching kernel prebuilts (and vendor if missing)..."
    (cd "$DEVICE_DIR" && ANDROID_BUILD_TOP="$TOP" bash ./setup.sh)
fi

if [ ! -f "$DEVICE_DIR/prebuilts/kernel/Image.gz" ] || \
   [ ! -f "$DEVICE_DIR/prebuilts/kernel/dtb.img" ] || \
   [ ! -f "$DEVICE_DIR/prebuilts/kernel/dtbo.img" ]; then
    die "Prebuilt kernel incomplete in $DEVICE_DIR/prebuilts/kernel (run setup.sh)."
fi

log "Checking disk/RAM (45 GB+ source, 16 GB RAM recommended)..."
df -h "$TOP" || true
free -h || true

cd "$TOP"
# AOSP/OrangeFox envsetup and lunch must be diagnosed without errexit
# hiding the command that returns non-zero. Keep nounset disabled throughout.
# shellcheck disable=SC1091
set +u
set +e
log "Sourcing build/envsetup.sh..."
# shellcheck source=/dev/null
. build/envsetup.sh
ENVSETUP_STATUS=$?
log "build/envsetup.sh exit status: $ENVSETUP_STATUS"

log "Selecting lunch target: $LUNCH_COMBO"
lunch "$LUNCH_COMBO"
LUNCH_STATUS=$?
log "lunch exit status: $LUNCH_STATUS"
set -e
set -u

# Some OrangeFox envsetup trees return 1 after loading device vendorsetup
# hooks even though the build functions and product configuration are valid.
# The authoritative check is whether the requested lunch target succeeds.
if [ "$ENVSETUP_STATUS" -ne 0 ]; then
    log "WARNING: envsetup returned $ENVSETUP_STATUS; validating via lunch result."
fi
[ "$LUNCH_STATUS" -eq 0 ] || die "lunch $LUNCH_COMBO returned $LUNCH_STATUS"

if [ "$DO_CLEAN" -eq 1 ]; then
    log "Running make clean..."
    make clean
fi

log "Building $BUILD_TARGET for $LUNCH_COMBO with $JOBS jobs..."
mka "$BUILD_TARGET" -j"$JOBS"

OUT_DIR="$TOP/out/target/product/$DEVICE"
IMG="$OUT_DIR/OrangeFox-unofficial-viva.img"
ZIP="$OUT_DIR/OrangeFox-unofficial-viva.zip"

if [ ! -f "$IMG" ] && [ -f "$OUT_DIR/boot.img" ]; then
    log "OrangeFox img not produced by post-process; copying boot.img -> $IMG"
    cp -f "$OUT_DIR/boot.img" "$IMG"
fi

log "Build outputs in $OUT_DIR:"
ls -lh "$OUT_DIR"/OrangeFox-* "$OUT_DIR"/boot.img 2>/dev/null || true

if [ -n "${GITHUB_OUTPUT:-}" ]; then
    {
        printf 'OUT_IMAGE=%s\n' "$IMG"
        printf 'OUT_ZIP=%s\n' "$ZIP"
        printf 'OUT_DIR=%s\n' "$OUT_DIR"
    } >> "$GITHUB_OUTPUT"
fi

if [ ! -f "$IMG" ]; then
    die "Expected recovery image $IMG was not produced."
fi

log "SUCCESS: $IMG"
