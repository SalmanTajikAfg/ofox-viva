#!/usr/bin/env bash
#
# Copyright (C) 2022-2026 The OrangeFox Recovery Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

set -euo pipefail

DEVICE_DIR="$(cd "$(dirname "$0")" && pwd)"
PREBUILT_DIR="$DEVICE_DIR/prebuilts/kernel"

KERNEL_URL="https://gitlab.com/mt6781-viva/android_device_xiaomi_viva-kernel"
KERNEL_BRANCH="lineage-20"
VENDOR_URL="https://gitlab.com/mt6781-viva/android_vendor_xiaomi_viva"
VENDOR_BRANCH="thirteen"
MTK_HARDWARE_URL="https://github.com/xiaomi-mt6781-fleur-dev/android_hardware_mediatek.git"
MTK_HARDWARE_BRANCH="lineage-20"
GOOGLE_INTERFACES_URL="https://github.com/aospa-surya/android_hardware_google_interfaces.git"
GOOGLE_INTERFACES_BRANCH="topaz"

if [ -n "${ANDROID_BUILD_TOP:-}" ] && [ -d "$ANDROID_BUILD_TOP/build/make" ]; then
    VENDOR_DIR="$ANDROID_BUILD_TOP/vendor/xiaomi/viva"
elif [ -d "$(cd "$DEVICE_DIR/../../.." && pwd)/build/make" ]; then
    VENDOR_DIR="$(cd "$DEVICE_DIR/../../.." && pwd)/vendor/xiaomi/viva"
else
    VENDOR_DIR="$DEVICE_DIR/vendor/xiaomi/viva"
fi

if [ -n "${ANDROID_BUILD_TOP:-}" ] && [ -d "$ANDROID_BUILD_TOP/build/make" ]; then
    MTK_HARDWARE_DIR="$ANDROID_BUILD_TOP/hardware/mediatek"
else
    MTK_HARDWARE_DIR="$DEVICE_DIR/hardware/mediatek"
fi
if [ -n "${ANDROID_BUILD_TOP:-}" ] && [ -d "$ANDROID_BUILD_TOP/build/make" ]; then
    GOOGLE_INTERFACES_DIR="$ANDROID_BUILD_TOP/hardware/google/interfaces"
else
    GOOGLE_INTERFACES_DIR="$DEVICE_DIR/hardware/google/interfaces"
fi

usage() {
    cat <<EOF
Usage: $(basename "$0") [--kernel-only] [--vendor-only] [--skip-vendor] [--skip-mtk-hardware] [--skip-google-interfaces] [--help]

Fetches the mt6781 viva prebuilt kernel and vendor tree for OrangeFox 12.1.
Kernel prebuilts are placed in: $PREBUILT_DIR
Vendor tree is placed in:       $VENDOR_DIR

Decryption blobs are NOT downloaded: copy them from your own HyperOS 1.0
(Android 13) firmware. See README.md in this device tree for the exact list.
EOF
}

DO_KERNEL=1
DO_VENDOR=1
DO_MTK_HARDWARE=1
DO_GOOGLE_INTERFACES=1
while [ "$#" -gt 0 ]; do
    case "$1" in
        --kernel-only) DO_VENDOR=0 ;;
        --vendor-only) DO_KERNEL=0 ;;
        --skip-vendor) DO_VENDOR=0 ;;
        --skip-mtk-hardware) DO_MTK_HARDWARE=0 ;;
        --skip-google-interfaces) DO_GOOGLE_INTERFACES=0 ;;
        --help|-h) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
    esac
    shift
done

fetch_repo() {
    local url="$1" branch="$2" dest="$3"
    if [ -d "$dest/.git" ]; then
        if [ -n "$(git -C "$dest" status --porcelain)" ]; then
            echo "ERROR: refusing to overwrite local changes in $dest" >&2
            return 1
        fi
        echo "Updating $dest ($branch)..."
        git -C "$dest" fetch --depth 1 origin "$branch"
        git -C "$dest" checkout -B "$branch" "origin/$branch"
    else
        if [ -e "$dest" ]; then
            echo "ERROR: $dest exists but is not a Git repository; refusing to delete it." >&2
            return 1
        fi
        echo "Cloning $url ($branch) -> $dest"
        mkdir -p "$(dirname "$dest")"
        git clone --depth 1 --branch "$branch" "$url" "$dest"
    fi
}

if [ "$DO_KERNEL" -eq 1 ]; then
    TMP_KERNEL="$(mktemp -d)"
    trap 'rm -rf "$TMP_KERNEL"' EXIT
    fetch_repo "$KERNEL_URL" "$KERNEL_BRANCH" "$TMP_KERNEL/kernel"
    mkdir -p "$PREBUILT_DIR"
    for f in Image.gz dtb.img dtbo.img; do
        if [ -f "$TMP_KERNEL/kernel/$f" ]; then
            cp -f "$TMP_KERNEL/kernel/$f" "$PREBUILT_DIR/$f"
        else
            echo "WARNING: missing $f in $KERNEL_URL ($KERNEL_BRANCH)" >&2
        fi
    done
    if [ -d "$TMP_KERNEL/kernel/modules" ]; then
        rm -rf "$PREBUILT_DIR/modules"
        cp -a "$TMP_KERNEL/kernel/modules" "$PREBUILT_DIR/modules"
    fi
    echo "Kernel prebuilts ready in $PREBUILT_DIR"
fi

if [ "$DO_VENDOR" -eq 1 ]; then
    fetch_repo "$VENDOR_URL" "$VENDOR_BRANCH" "$VENDOR_DIR"
    echo "Vendor tree ready in $VENDOR_DIR"
fi

if [ "$DO_MTK_HARDWARE" -eq 1 ]; then
    fetch_repo "$MTK_HARDWARE_URL" "$MTK_HARDWARE_BRANCH" "$MTK_HARDWARE_DIR"
    echo "MediaTek hardware common tree ready in $MTK_HARDWARE_DIR"
fi

if [ "$DO_GOOGLE_INTERFACES" -eq 1 ]; then
    fetch_repo "$GOOGLE_INTERFACES_URL" "$GOOGLE_INTERFACES_BRANCH" "$GOOGLE_INTERFACES_DIR"
    echo "Google hardware interfaces tree ready in $GOOGLE_INTERFACES_DIR"
fi

echo
echo "IMPORTANT: Android 13 FBE decryption requires proprietary blobs from YOUR OWN"
echo "HyperOS 1.0 (Android 13) firmware for viva. Copy at minimum:"
echo "  recovery/root/system/bin/android.hardware.keymaster@4.1-service.beanpod"
echo "  recovery/root/system/bin/android.hardware.gatekeeper@1.0-service"
echo "  recovery/root/system/bin/teei_daemon"
echo "  recovery/root/system/bin/mtk_plpath_utils"
echo "  recovery/root/vendor/lib64/hw/gatekeeper.beanpod.so"
echo "  recovery/root/vendor/lib64/hw/kmsetkey.beanpod.so"
echo "  recovery/root/vendor/lib64/hw/libSoftGatekeeper.so"
echo "  recovery/root/vendor/lib64/libTEECommon.so"
echo "  recovery/root/vendor/lib64/libteei_daemon_vfs.so"
echo "  recovery/root/vendor/lib64/libimsg_log.so"
echo "  recovery/root/vendor/thh/ta/*.ta"
echo "See README.md for details."
