# Device, Firmware, Backup, Install

## Device

- Device: POCO X3 NFC.
- Codename: `surya`.
- Model: `M2007J20CG`.
- Serial visible to tools: `<device-serial>`.
- Bootloader: unlocked; critical unlocked was observed in fastboot.
- Original captured Android/MIUI state: Android 12, MIUI `V14.0.2.0.SJGMIXM`.

## Local Tools

Known Windows paths:

```text
C:\Program Files\platform-tools\adb.exe
C:\Program Files\platform-tools\fastboot.exe
```

Workspace has local folders for Xiaomi drivers, MiFlash unlock, recoveries, firmware, backups.

## Main Backup

Primary backup folder:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400
```

Important saved metadata:

- `getprop.txt`
- `partitions-by-name.txt`
- `fastboot-getvar-all.txt`
- `fastboot-oem-device-info.txt`
- `MANIFEST.txt`

Unique/important partition dumps:

```text
critical-partitions/persist.img
critical-partitions/modemst1.img
critical-partitions/modemst2.img
critical-partitions/fsg.img
critical-partitions/fsc.img
critical-partitions/bluetooth.img
extra-partitions/boot.img
extra-partitions/recovery.img
extra-partitions/dtbo.img
extra-partitions/vbmeta.img
extra-partitions/vbmeta_system.img
extra-partitions/modem.img
```

Dump method that produced clean images:

```powershell
cmd.exe /c "adb exec-out cat /dev/block/bootdevice/by-name/<partition> > ""<output.img>"""
```

Avoid `adb exec-out dd` for binary dumps here; `dd` stats leaked into output during an early attempt.

## Recovery

Temporary TWRP boot image used:

```text
D:\projects\pocox3\recoveries\twrp-3.7.1_12-1-surya-19.06.img
```

Source URL:

```text
https://sourceforge.net/projects/surya-aosp/files/Recovery/twrp-3.7.1_12-1-surya-19.06.img/download
```

Boot command:

```powershell
adb reboot bootloader
fastboot boot .\recoveries\twrp-3.7.1_12-1-surya-19.06.img
```

This was temporary boot only; recovery was not flashed permanently.

## Stock / Base Firmware

Current stock firmware originally identified:

```text
surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz
```

Ubuntu Touch required Android 10 base:

```text
surya_global_images_V12.0.9.0.QJGMIXM_20210508.0000.00_10.0_global_1b411d7477.tgz
```

The Android 10 fastboot ROM was downloaded, verified, extracted, and flashed with `flash_all.bat`.

Never use `flash_all_lock.bat`.

## Ubuntu Touch Install

Installed with UBports Installer after flashing Android 10 base.

The user reported Ubuntu Touch booted successfully.

Post-install:

- developer mode enabled;
- ADB available as `phablet`;
- SSH enabled;
- system identified as Ubuntu Touch / Ubuntu 24.04 base with Android container.
