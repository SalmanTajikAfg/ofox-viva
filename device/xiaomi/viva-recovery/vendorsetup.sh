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

FDEVICE="viva"

fox_get_target_device() {
    # Do not let a failed grep/empty BASH_ARGV abort the parent build shell
    # (build.sh intentionally runs with errexit and pipefail enabled).
    local source_context="${BASH_SOURCE[*]:-} ${BASH_ARGV[*]:-}"
    case "$source_context" in
        *"$FDEVICE"*) FOX_BUILD_DEVICE="$FDEVICE" ;;
        *) return 0 ;;
    esac
}

if [ -z "${1:-}" ] && [ -z "${FOX_BUILD_DEVICE:-}" ]; then
    fox_get_target_device
fi

if [ "${1:-}" = "$FDEVICE" ] || [ "${FOX_BUILD_DEVICE:-}" = "$FDEVICE" ]; then
    export FOX_BUILD_DEVICE="viva"
    export OF_MAINTAINER="OrangeFox-viva"
    export FOX_MAINTAINER_PATCH_VERSION="1"
    export FOX_VARIANT="A13"
    export FOX_BUILD_TYPE="Unofficial"
    export ALLOW_MISSING_DEPENDENCIES=true
    export LC_ALL="C"
    export TW_DEFAULT_LANGUAGE="en"

    # Virtual A/B + recovery-as-boot (no dedicated recovery partition)
    export FOX_AB_DEVICE=1
    export FOX_VIRTUAL_AB_DEVICE=1
    export OF_VIRTUAL_AB_DEVICE=1
    export OF_AB_DEVICE_WITH_RECOVERY_PARTITION=0
    export FOX_RECOVERY_BOOT_PARTITION="/dev/block/platform/bootdevice/by-name/boot"
    export FOX_RECOVERY_SYSTEM_PARTITION="/dev/block/mapper/system"
    export FOX_RECOVERY_VENDOR_PARTITION="/dev/block/mapper/vendor"
    export TARGET_DEVICE_ALT="viva"
    export OF_TARGET_DEVICES="viva"

    # Magisk boot patching + AVB 2.0 / vbmeta
    export OF_USE_MAGISKBOOT=1
    export OF_USE_MAGISKBOOT_FOR_ALL_PATCHES=1
    export OF_FORCE_MAGISKBOOT_BOOT_PATCH_MIUI=1
    export OF_PATCH_AVB20=1
    export OF_SUPPORT_VBMETA_AVB2_PATCHING=1

    # Android 13 FBE / metadata decryption (keymaster 4.1, gatekeeper beanpod)
    export OF_DEFAULT_KEYMASTER_VERSION=4.1
    export OF_DONT_PATCH_ENCRYPTED_DEVICE=1
    export OF_NO_RELOAD_AFTER_DECRYPTION=1
    export OF_FBE_METADATA_MOUNT_IGNORE=1
    export OF_FIX_DECRYPTION_ON_DATA_MEDIA=1
    export OF_IGNORE_LOGICAL_MOUNT_ERRORS=1
    export OF_UNBIND_SDCARD_F2FS=1
    export OF_SUPPORT_OZIP_DECRYPTION=1

    # Dynamic partitions / compression / treble
    export OF_DYNAMIC_FULL_SIZE=9126805504
    export OF_FORCE_PREBUILT_KERNEL=1
    export OF_USE_LZMA_COMPRESSION=1
    export OF_NO_TREBLE_COMPATIBILITY_CHECK=1
    export OF_ENABLE_LPTOOLS=1
    export OF_VANILLA_BUILD=1
    export OF_NO_MIUI_PATCH_WARNING=1
    export OF_DISABLE_MIUI_OTA_BY_DEFAULT=1
    export OF_USE_GREEN_LED=0
    export OF_FL_PATH1="/system/flashlight"

    # Shell and utilities
    export FOX_USE_TWRP_RECOVERY_IMAGE_BUILDER=1
    export FOX_USE_BASH_SHELL=1
    export FOX_ASH_IS_BASH=1
    export FOX_USE_TAR_BINARY=1
    export FOX_USE_SED_BINARY=1
    export FOX_USE_XZ_UTILS=1
    export FOX_USE_NANO_EDITOR=1
    export FOX_ENABLE_APP_MANAGER=1
    export FOX_DELETE_AROMAFM=1
    export OF_QUICK_BACKUP_LIST="/boot;/data;"

    # Screen settings
    export OF_SCREEN_H=2400
    export OF_STATUS_H=100
    export OF_STATUS_INDENT_LEFT=48
    export OF_STATUS_INDENT_RIGHT=48
    export OF_HIDE_NOTCH=1
    export OF_CLOCK_POS=1

    # Lunch target is declared in AndroidProducts.mk via COMMON_LUNCH_CHOICES.

    if [ -n "${FOX_BUILD_LOG_FILE:-}" ] && [ -f "$FOX_BUILD_LOG_FILE" ]; then
        # A category with no matching exports must not fail the whole build.
        export | grep "FOX" >> "$FOX_BUILD_LOG_FILE" || true
        export | grep "OF_" >> "$FOX_BUILD_LOG_FILE" || true
        export | grep "TARGET_" >> "$FOX_BUILD_LOG_FILE" || true
        export | grep "TW_" >> "$FOX_BUILD_LOG_FILE" || true
    fi
fi

# This file is sourced by envsetup.sh; always return success after setup.
:
