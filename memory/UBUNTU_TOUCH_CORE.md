# Ubuntu Touch Core Services

## Access

User: `phablet`.

SSH was enabled and a local Windows public key was installed into:

```text
/home/phablet/.ssh/authorized_keys
```

SSH pattern:

```powershell
ssh -i $env:USERPROFILE\.ssh\<private-key-name> -o IdentitiesOnly=yes phablet@<phone-ip>
```

Find current Wi-Fi IP:

```powershell
adb shell "ip -br addr show wlan0"
```

Do not store sudo passwords in notes.

## Xray / VLESS

Xray installed under:

```text
/home/phablet/.local/opt/xray
/home/phablet/.config/xray/config.json
/home/phablet/.config/systemd/user/xray.service
```

The VLESS/REALITY config was tested successfully through SOCKS forwarding. Keep the actual URI, UUID, public key, and secret config out of notes.

Local proxy listeners:

```text
127.0.0.1:10808 SOCKS
127.0.0.1:10809 HTTP
```

## System Proxy

GNOME/Lomiri proxy settings were set to manual mode:

```text
HTTP  127.0.0.1:10809
HTTPS 127.0.0.1:10809
SOCKS 127.0.0.1:10808
```

Environment file:

```text
/home/phablet/.config/environment.d/10-xray-proxy.conf
```

This is application/system proxy, not a full TUN VPN.

## Lockscreen Status Server

Status file:

```text
/home/phablet/status_text
```

C status server:

```text
/home/phablet/.local/bin/pocox3-status-server
/home/phablet/.config/systemd/user/pocox3-status-server.service
```

Endpoint:

```text
http://127.0.0.1:8765/status
```

Updater:

```text
/home/phablet/.local/bin/pocox3-status-updater
/home/phablet/.config/systemd/user/pocox3-status-updater.timer
```

Status text contains IP, SSH, battery, VPN, free RAM, and free disk. RAM/disk values are cached to avoid too frequent checks.

## Toolchain / Packages

Compiler intentionally installed for future work:

```text
gcc
make
libc6-dev
```

Important package caveat from 2026-05-06:

- Installing build dependencies for `lomiri-indicator-network` upgraded `udev`/`systemd`.
- That likely reactivated `/usr/lib/udev/rules.d/50-firmware.rules`.
- If Wi-Fi/modem disappears after apt work, read `../WIFI_RECOVERY.md`.

## Rootfs

Root filesystem is normally read-only.

For system edits:

```bash
sudo mount -o remount,rw /
# edit
sudo mount -o remount,ro /
```

After package installs, remount ro may fail until reboot because deleted libraries are still mapped.
