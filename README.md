# ofox-viva
# OrangeFox برای Redmi Note 11 Pro 4G (viva) — اندروید ۱۳

این مخزن دو مسیر برای داشتن ریکاوری OrangeFox روی **Redmi Note 11 Pro 4G (کدنام `viva`)** با اندروید ۱۳ (HyperOS 1.0) را پوشش می‌دهد:

1. **استفاده از بیلد آماده (غیررسمی)** — سریع‌تر، بدون کامپایل.
2. **ساخت OrangeFox از سورس** — با گردش کار GitHub Actions یا اسکریپت‌های محلی.

> **توجه مهم — مدل دقیق:** کدنام `viva` مخصوص نسخه **4G** (مدل `2201116TG`، Helio G96 / MT6781) است. نسخه هندی 4G با کدنام `vida` (`2201116TI`) است و نسخه **5G** کدنامی کاملاً متفاوت (`veux`/`peux` یا `pissarro`) دارد. ایمیج مربوط به 5G را روی این دستگاه فلش نکنید.

## وضعیت پشتیبانی

- سایت رسمی OrangeFox (`orangefox.download`) هنوز صفحه اختصاصی برای `viva` ندارد؛ بنابراین بیلدهای موجود **غیررسمی (Unofficial)** هستند.
- بیلد شناخته‌شده و سازگار با اندروید ۱۲/۱۳: **OrangeFox R11.1.1 Beta-Stable** (تاریخ ۲۰ ژوئیه ۲۰۲۳، بر پایه منیفست `fox_12.1`) توسط `setupzx1`:
  - [تاپیک XDA](https://xdaforums.com/t/recovery-12-13-unofficial-orangefox-recovery-project-r11-0-beta-stable.4600263/)
  - [صفحه پروژه SourceForge](https://sourceforge.net/projects/device-xiaomi-viva-orangefox/files/)
- بیلدهای جامعه دیگری نیز در کانال‌های تلگرامی مربوط به `viva` منتشر شده‌اند؛ همیشه قبل از فلش، نسخه و کدنام را بررسی کنید.

## ویژگی‌های سخت‌افزاری مؤثر در ساخت ریکاوری

| مورد | مقدار |
|---|---|
| کدنام / پلتفرم | `viva` / `mt6781` (Helio G96) |
| پارتیشن ریکاوری | **ندارد** — ریکاوری داخل پارتیشن `boot` است (`BOARD_USES_RECOVERY_AS_BOOT`) |
| طرح پارتیشن | Virtual A/B + Dynamic Partitions (`super`: system, vendor, product, system_ext, odm) |
| اندازه پارتیشن `boot` | ۱۲۸ مگابایت (`134217728` بایت)، هدر boot image نسخه ۲، صفحه ۲۰۴۸ بایت |
| فایل‌سیستم `/data` | `f2fs` با رمزگذاری `inlinecrypt` |
| شاخه OrangeFox مناسب اندروید ۱۳ | `fox_12.1` (R11.x) |

## ساختار این مخزن

| مسیر | نقش |
|---|---|
| `scripts/setup-build-env.sh` | نصب وابستگی‌های ساخت اوبونتو، `repo` و `ccache` |
| `scripts/build.sh` | سینک سورس‌های `fox_12.1`، قرار دادن درخت دستگاه و کامپایل `bootimage` |
| `scripts/fetch-prebuilt.sh` | دریافت بیلد آماده غیررسمی `viva` و بررسی یکپارچگی |
| `.github/workflows/build-orangefox-viva.yml` | ساخت ابری رایگان با GitHub Actions (بدون نیاز به سخت‌افزار قوی) |
| `device/xiaomi/viva-recovery/` | تنظیمات اختصاصی OrangeFox برای `viva` و اندروید ۱۳ (`vendorsetup.sh`, `BoardConfig.mk`, `recovery.fstab`) |
| `device/xiaomi/viva-recovery/setup.sh` | دریافت کرنل پیش‌ساختهٔ MT6781 و درخت vendor |
| `docs/FLASHING-fa.md` | آموزش گام‌به‌گام فلش و بازگشت به استوک |
| `docs/TROUBLESHOOTING-fa.md` | رفع مشکلات رایج (رمزگذاری، ری‌بوت ۱۰ دقیقه‌ای، ویبره) |

## کدام مسیر را انتخاب کنم؟

- **فقط می‌خواهید OrangeFox روی گوشی نصب شود:** [آموزش فلش بیلد آماده](docs/FLASHING-fa.md) را دنبال کنید.
- **می‌خواهید خودتان ریکاوری بسازید / آن را شخصی‌سازی کنید:** حداقل به **۴۵ گیگابایت فضای آزاد** و **۱۶ گیگابایت RAM** (یا GitHub Actions) نیاز دارید؛ سپس به [بخش ساخت از سورس](#ساخت-از-سورس) بروید.

## ساخت از سورس (خلاصه)

1. محیط لینوکس اوبونتو ۲۲٫۰۴ یا ۲۴٫۰۴ آماده کنید:
   ```bash
   bash ./scripts/setup-build-env.sh
   ```
2. با `bash ./device/xiaomi/viva-recovery/setup.sh` کرنل پیش‌ساختهٔ MT6781 و درخت vendor را دریافت کنید و بلاب‌های مربوط به فریم‌ور **HyperOS 1.0 اندروید ۱۳** دستگاه خودتان را (به‌ویژه فایل‌های keymaster/keystore و vendor مربوط به رمزگذاری) تهیه و در اختیار بیلد قرار دهید؛ برای رمزگذاری اندروید ۱۳ این فایل‌ها باید دقیقاً با فریم‌ور نصب‌شده مطابقت داشته باشند.
3. بیلد را اجرا کنید:
   ```bash
   bash ./scripts/build.sh
   ```
   یا برای ساخت ابری، مخزن را به GitHub بفرستید و workflow مربوط به `build-orangefox-viva.yml` را از تب **Actions** اجرا کنید و فایل خروجی را از قسمت **Artifacts** دانلود کنید.
4. خروجی در مسیر `out/target/product/viva/OrangeFox-unofficial-viva.img` (و بسته فلش‌پذیر `.zip`) قرار می‌گیرد.

> متغیرهای مخصوص OrangeFox (`FOX_*` / `OF_*`) حتماً باید در `vendorsetup.sh` یا خط فرمان export شوند، نه در فایل‌های `.mk`؛ این موضوع در `device/xiaomi/viva-recovery/vendorsetup.sh` رعایت شده است.

## هشدارها قبل از شروع

- بوتلودر باید **باز (Unlocked)** باشد؛ باز کردن بوتلودر، اطلاعات گوشی را پاک می‌کند.
- از تمام داده‌ها، عکس‌ها و فایل‌های داخلی یک **نسخه پشتیبان** تهیه کنید.
- فلش ریکاوری اشتباه (مثلاً بیلد 5G) می‌تواند دستگاه را به بوت‌لوپ ببرد.
- نصب ریکاوری سفارشی ممکن است از لحاظ گارانتی و برخی سرویس‌های بانکی/DRM تأثیرگذار باشد؛ مسئولیت هرگونه آسیب بر عهده کاربر است.

## منابع

- [مستندات رسمی ساخت OrangeFox](https://wiki.orangefox.tech/dev/building)
- [سورس‌های sync OrangeFox](https://gitlab.com/OrangeFox/sync)
- [درخت دستگاه LineageOS 20 برای viva](https://gitlab.com/mt6781-viva/android_device_xiaomi_viva)
- [کرنل پیش‌ساخته viva](https://gitlab.com/mt6781-viva/android_device_xiaomi_viva-kernel)
