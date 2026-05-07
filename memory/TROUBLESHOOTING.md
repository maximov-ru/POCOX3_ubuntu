# Troubleshooting Notes

## First Checks

```powershell
adb devices -l
adb shell "uptime; ip -br link; nmcli general status; nmcli device status"
```

If Wi-Fi hardware is missing:

```powershell
adb shell "ls -l /usr/lib/udev/rules.d/50-firmware*"
```

If active `/usr/lib/udev/rules.d/50-firmware.rules` exists, read `../WIFI_RECOVERY.md`.

## Android Container

Status:

```bash
systemctl status lxc-android-config.service --no-pager -l
sudo lxc-info -n android
```

Useful Android properties:

```bash
sudo lxc-attach -n android -- sh -c 'getprop vendor.peripheral.modem.state; getprop init.svc.cnss-daemon; getprop init.svc.vendor.wifi_hal_legacy; getprop init.svc.wificond' x
```

Use trailing `x` with `lxc-attach` commands to avoid shell/argument garbage landing in the command.

## Wi-Fi / Modem Logs

```bash
sudo dmesg -T | grep -Ei 'wlan|wifi|cnss|icnss|modem|mss|firmware|subsys|ueventd|rmt_storage|tftp|qca_cld|Timed-out'
```

Good signs:

```text
modem: Brought out of reset
modem: Power/Clock ready interrupt received
icnss: WLAN FW is ready
wlan0 connected
```

Bad signs:

```text
firmware modem.mdt: _request_firmware_load: firmware state wait timeout
modem: Failed to locate modem.mdt
Timed-out in wlan_hdd_state_ctrl_param_write
```

## Services

User services:

```bash
systemctl --user is-active xray pocox3-status-server pocox3-status-updater.timer pocox3-router-ui lomiri-indicator-network
```

Status endpoint:

```bash
wget -qO- http://127.0.0.1:8765/status
```

## Rootfs Edits

```bash
sudo mount -o remount,rw /
# edit one specific thing
sudo mount -o remount,ro /
```

If remount ro fails after apt work, reboot normally and check again.

## Screenshot

See `LOMIRI_UI.md`. Key point:

```text
Use /run/mir_socket
```

not:

```text
/run/user/32011/mir_socket_trusted
```

## Hotspot State

NetworkManager:

```bash
nmcli connection show
nmcli device status
```

Lomiri Connectivity:

```bash
XDG_RUNTIME_DIR=/run/user/32011 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/32011/bus \
gdbus introspect --session --dest com.lomiri.connectivity1 --object-path /com/lomiri/connectivity1/NetworkingStatus
```

Expected idle state:

```text
HotspotStored=true
HotspotEnabled=false
```

## Package Upgrade Watch

After installing development packages or running `apt upgrade`, check:

```bash
ls -l /usr/lib/udev/rules.d/50-firmware*
```

The active stub must remain disabled.
