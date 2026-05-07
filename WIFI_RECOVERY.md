# Wi-Fi recovery on POCO X3 NFC Ubuntu Touch

Date: 2026-05-07.

This is the standalone record of the Wi-Fi failure after reboot, what caused it, and how to fix it if it returns.

## Short Version

Wi-Fi disappeared because host `udev` re-enabled an active firmware failure stub:

```text
/usr/lib/udev/rules.d/50-firmware.rules
```

Its content:

```text
SUBSYSTEM=="firmware", ACTION=="add", ATTR{loading}="-1"
```

On this Halium/Ubuntu Touch setup Android `ueventd` must serve modem firmware such as `modem.mdt`. The host udev stub races it and tells the kernel that firmware loading failed. Then modem never starts, and Wi-Fi never appears.

Fix:

```bash
sudo mv /usr/lib/udev/rules.d/50-firmware.rules /usr/lib/udev/rules.d/50-firmware.rules.pocox3-disabled-20260507
sudo udevadm control --reload-rules
sudo reboot
```

Expected state after fix:

```text
/usr/lib/udev/rules.d/50-firmware.rules.disabled
/usr/lib/udev/rules.d/50-firmware.rules.pocox3-disabled-20260507
```

There must be no active `/usr/lib/udev/rules.d/50-firmware.rules`.

## Symptoms

Observed after reboot:

```text
nmcli general status -> WIFI-HW missing
ip -br link -> no wlan0, no ap0
vendor.peripheral.modem.state -> OFFLINE
```

Kernel log showed:

```text
firmware modem.mdt: _request_firmware_load: firmware state wait timeout: rc = -2
subsys-pil-tz 4080000.qcom,mss: modem: Failed to locate modem.mdt(rc:-11)
Timed-out in wlan_hdd_state_ctrl_param_write
```

Android services were running, but modem was not:

```text
init.svc.cnss-daemon = running
init.svc.vendor.wifi_hal_legacy = running
init.svc.wificond = running
vendor.peripheral.modem.state = OFFLINE
```

## What It Was Not

We tested whether our hotspot work caused the breakage:

- restored stock `lomiri-indicator-network-service`;
- disabled `/etc/NetworkManager/dispatcher.d/90-pocox3-router-extras`;
- rebooted.

Wi-Fi still stayed missing, so the hotspot patch and dispatcher were not the root cause.

We also tried firmware-loader experiments that did not fix boot:

- set `/sys/module/firmware_class/parameters/path` to `/android/vendor/firmware_mnt/image`;
- increased `/sys/class/firmware/timeout`;
- copied `modem.*` into `/lib/firmware`;
- created a boot-time test unit before `lxc-android-config.service`.

These were removed after testing.

## Actual Root Cause

The active host udev file:

```text
/usr/lib/udev/rules.d/50-firmware.rules
```

was the Ubuntu `udev` stub that immediately fails userspace firmware loading:

```text
SUBSYSTEM=="firmware", ACTION=="add", ATTR{loading}="-1"
```

On this device there was already a sibling:

```text
/usr/lib/udev/rules.d/50-firmware.rules.disabled
```

That strongly indicates the active rule is supposed to stay disabled on this Ubuntu Touch/Halium port.

The active rule was probably restored by `apt` on 2026-05-06 while installing build dependencies for `lomiri-indicator-network`. Apt history showed `udev` and `systemd` were upgraded from `255.4-1ubuntu8.12` to `255.4-1ubuntu8.15`.

## Verified Fix

Disable the active stub:

```bash
sudo mv /usr/lib/udev/rules.d/50-firmware.rules /usr/lib/udev/rules.d/50-firmware.rules.pocox3-disabled-20260507
sudo udevadm control --reload-rules
sudo reboot
```

Verify after reboot:

```bash
ls -l /usr/lib/udev/rules.d/50-firmware*
ip -br link show wlan0
nmcli general status
nmcli device status
```

Expected:

```text
wlan0 UP
WIFI-HW enabled
WIFI enabled
CONNECTIVITY full
```

Lomiri Connectivity should report:

```text
Status='online'
WifiEnabled=true
ModemAvailable=true
HotspotStored=true
HotspotEnabled=false
```

Good dmesg signs:

```text
ueventd: firmware: loading 'modem.mdt'
subsys-pil-tz 4080000.qcom,mss: modem: Brought out of reset
subsys-pil-tz 4080000.qcom,mss: modem: Power/Clock ready interrupt received
icnss: WLAN FW is ready
wlan0 connected
```

## PC/ADB Check Pattern

From the Windows workspace:

```powershell
adb shell "ls -l /usr/lib/udev/rules.d/50-firmware*"
adb shell "ip -br link; nmcli general status; nmcli device status"
```

If the active file returned after an upgrade, fix through ADB using a sudo password placeholder:

```powershell
adb shell "printf '%s\n' '<sudo-password>' | sudo -S sh -c 'mv /usr/lib/udev/rules.d/50-firmware.rules /usr/lib/udev/rules.d/50-firmware.rules.pocox3-disabled-$(date +%Y%m%d); udevadm control --reload-rules; reboot'"
```

Do not write the real sudo password into notes.

## Current Final State

After the fix and control reboot on 2026-05-07:

- `wlan0` came up.
- Phone connected to upstream Wi-Fi `<upstream-wifi-ssid-1>`.
- NetworkManager reported full connectivity.
- Lomiri reported modem available and online.
- Our hotspot integration was restored and did not break Wi-Fi:
  - patched `lomiri-indicator-network-service` active;
  - `/etc/NetworkManager/dispatcher.d/90-pocox3-router-extras` active;
  - `HotspotStored=true`;
  - `HotspotEnabled=false`.

## Future Warning

If Wi-Fi disappears again after `apt upgrade`, reinstalling `udev`, or installing development packages, check this file first. The likely fix is to disable the recreated active `/usr/lib/udev/rules.d/50-firmware.rules` again.
