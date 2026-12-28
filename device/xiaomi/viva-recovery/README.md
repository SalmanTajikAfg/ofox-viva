# OrangeFox device tree — Redmi Note 11 Pro 4G (`viva`, Android 13)

OrangeFox 12.1 (`fox_12.1`, R11.x) recovery adapter for **Redmi Note 11 Pro 4G**
(`viva`, `2201116TG`, Helio G96 / MT6781) running **HyperOS 1.0 / Android 13**.

Do **not** use this tree for Redmi Note 11 Pro 4G India (`vida`) or the 5G
variants (`veux`/`peux`/`pissarro`).

## Build layout

`BoardConfig.mk` uses `DEVICE_PATH := device/xiaomi/viva` because AOSP only
auto-discovers `BoardConfig.mk` from `device/<vendor>/<TARGET_DEVICE>/`. When
building, copy or symlink this directory into the synced OrangeFox source as
`device/xiaomi/viva`:

```bash
cp -a device/xiaomi/viva-recovery/. "$ANDROID_BUILD_TOP/device/xiaomi/viva/"
# or, from the build root:
ln -s "$PWD/device/xiaomi/viva-recovery" device/xiaomi/viva
```

Then source `vendorsetup.sh` and build:

```bash
cd "$ANDROID_BUILD_TOP"
. device/xiaomi/viva/vendorsetup.sh viva
lunch twrp_viva-eng
m bootimage
```

All `FOX_*` / `OF_*` variables are exported in `vendorsetup.sh` (shell), never
in `.mk` files, as required by OrangeFox.

## Prebuilts and vendor

Run `./setup.sh` to fetch:

- Kernel prebuilts (`Image.gz`, `dtb.img`, `dtbo.img`, `modules/`) from
  `https://gitlab.com/mt6781-viva/android_device_xiaomi_viva-kernel` (`lineage-20`)
  into `prebuilts/kernel/`.
- Vendor tree from `https://gitlab.com/mt6781-viva/android_vendor_xiaomi_viva`
  (`thirteen`) into `vendor/xiaomi/viva` of the build root.

## Required user-supplied proprietary blobs (Android 13 decryption)

This tree intentionally contains **no proprietary binaries**. Android 13 FBE
decryption (`TW_INCLUDE_CRYPTO`, `TW_INCLUDE_CRYPTO_FBE`,
`TW_INCLUDE_FBE_METADATA_DECRYPT`, `OF_DEFAULT_KEYMASTER_VERSION=4.1`) requires
keymaster 4.1 / gatekeeper / MicroTrust TEE binaries that **must match your own
device's HyperOS 1.0 Android 13 firmware**. Extract them from the stock
`vendor` / `system` partitions of your firmware and place them under
`recovery/root/` (relative to this directory):

| Destination | Purpose |
|---|---|
| `system/bin/android.hardware.keymaster@4.1-service.beanpod` | Keymaster 4.1 HAL |
| `system/bin/android.hardware.gatekeeper@1.0-service` | Gatekeeper HAL |
| `system/bin/teei_daemon` | MicroTrust TEE daemon |
| `system/bin/mtk_plpath_utils` | MTK A/B boot-region mapping |
| `vendor/lib64/hw/gatekeeper.beanpod.so` | Gatekeeper implementation |
| `vendor/lib64/hw/kmsetkey.beanpod.so` | Keymaster implementation |
| `vendor/lib64/hw/libSoftGatekeeper.so` | Software gatekeeper fallback |
| `vendor/lib64/hw/android.hardware.gatekeeper@1.0-impl.so` | Gatekeeper HIDL impl |
| `vendor/lib64/libTEECommon.so` | TEE client library |
| `vendor/lib64/libteei_daemon_vfs.so` | TEE daemon VFS helper |
| `vendor/lib64/libimsg_log.so` | TEE logging helper |
| `vendor/thh/ta/*.ta` | MicroTrust trusted applications |
| `vendor/firmware/goodix_*.bin` | Fingerprint firmware (if needed) |

If `/data` cannot be decrypted after flashing, the cause is almost always a
mismatch between these blobs and the installed firmware.

## Partition layout

Virtual A/B + dynamic partitions: `super` (`main` group, 9126805504 bytes) holds
`vendor`, `system`, `system_ext`, `product`, `odm`. There is **no dedicated
`recovery` partition** — OrangeFox is flashed to `boot`
(`BOARD_USES_RECOVERY_AS_BOOT := true`), boot image header v2, 2048-byte pages,
128 MiB `boot`, LZMA ramdisk (`BOARD_RAMDISK_USE_LZMA`, `OF_USE_LZMA_COMPRESSION`).
`/data` is `f2fs` with `inlinecrypt` and FBE v2.

## Sources

- LineageOS 20 device tree: `https://gitlab.com/mt6781-viva/android_device_xiaomi_viva`
- OrangeFox 12.1 build variables: `https://wiki.orangefox.tech/dev/build_vars`
