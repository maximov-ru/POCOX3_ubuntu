# POCO X3 NFC project notes

Workspace: `D:\projects\pocox3`

## Device goal

The user has a POCO X3 NFC and wants to repurpose it as a Linux server.
Bootloader is reported by the user as already unlocked.

Primary device identifiers to verify:

- POCO X3 NFC codename: `surya`
- Indian POCO X3 variant codename: `karna`
- Expected supported models for surya/karna family: `M2007J20CG`, `M2007J20CI`

## OS options already discussed

- `postmarketOS`: best fit for a real GNU/Linux-style server. POCO X3 NFC appears in postmarketOS as `xiaomi-surya`, generic `qcom-sm7150`, community support, mainline kernel reported by wiki search as 6.13.7. Best target if the user wants SSH and normal Linux packages, but likely rougher.
- `LineageOS + Termux`: most practical stable path for a phone-as-server. Official LineageOS page for `surya` showed current LineageOS 22.2 / Android 15 at the time of lookup. Best low-risk starting point.
- `Ubuntu Touch`: supported by UBports for Xiaomi Poco X3 NFC / X3 `surya`, installable with UBports Installer, useful as a Linux phone, less ideal for headless server use.
- `/e/OS`: Android-derived privacy ROM, usable with Termux but not especially server-oriented.
- PixelOS/crDroid/Halcyon and similar Android ROMs: possible, but mostly useful as Android ROMs plus Termux.

## Current local tooling

Checked on 2026-05-05:

- `adb`: `C:\Program Files\platform-tools\adb.exe`
- `fastboot`: `C:\Program Files\platform-tools\fastboot.exe`
- Existing local folders include `adbinstaller`, `Driver Xiaomi Fastboot`, `fastboot_r29.0.6-windows`, `miflash_unlock_en_7.6.727.43`

## Connection status on 2026-05-05

Commands run from `D:\projects\pocox3`:

```powershell
adb devices -l
fastboot devices -l
adb start-server; adb devices -l
Get-PnpDevice -PresentOnly | Where-Object { $_.FriendlyName -match 'Android|ADB|Fastboot|Xiaomi|POCO|Qualcomm|MTP|Portable' } | Select-Object Status,Class,FriendlyName,InstanceId
```

Result:

- `adb devices -l`: no attached devices.
- `fastboot devices -l`: no attached devices.
- Windows PnP filter did not show an Android/MTP/Fastboot/Xiaomi/POCO/Qualcomm phone. Only unrelated Bluetooth speaker entries matched.

Initial conclusion: the PC did not see the phone over USB, so no properties or partition backups could be read at that moment.

Later on 2026-05-05 the device became visible over ADB:

```text
<device-serial> device product:surya_global model:M2007J20CG device:surya
```

Windows then showed:

- `POCO X3 NFC` as WPD/MTP
- `Android Composite ADB Interface`

The device was rebooted to fastboot with `adb reboot bootloader` and became visible as:

```text
<device-serial> fastboot
```

Windows showed `Android Bootloader Interface`.

The phone was returned to Android with `fastboot reboot` and came back on ADB.

## Confirmed device state

Captured in `D:\projects\pocox3\backups\poco-x3-20260505-000400`.

Important properties:

- Serial visible to tools: `<device-serial>`
- Product: `surya_global`
- Codename: `surya`
- Model: `M2007J20CG`
- Android: `12`
- MIUI build: `V14.0.2.0.SJGMIXM`
- MIUI version name: `V140`
- Build fingerprint: `POCO/surya_global/surya:12/SKQ1.211019.001/V14.0.2.0.SJGMIXM:user/release-keys`
- HW version: `4.30.0`
- `ro.boot.flash.locked`: `0`
- `ro.boot.verifiedbootstate`: `orange`
- Kernel: `Linux 4.14.190-perf-gc58615f0c505`, built Mon Jun 12 20:45:59 CST 2023

Fastboot state:

- `product: surya`
- `unlocked: yes`
- `Device unlocked: true`
- `Device critical unlocked: true`
- `secure: yes`
- `anti: 2`
- `variant: SM7 UFS`
- `is-userspace: no`
- `max-download-size: 805306368`
- `kernel: uefi`

Storage:

- `/data` reported as 105G total, 13G used, 91G available.
- Battery at capture time: 87%, AC powered, temperature 32.3 C.

ADB/root status:

- `adb shell id`: `uid=2000(shell)`
- `su`: inaccessible/not found
- critical block devices are `brw------- root root`

Conclusion: normal Android ADB cannot read raw partitions. Unique partition dumps require booting a custom recovery or otherwise obtaining root in recovery/root shell.

## Saved files

Backup folder:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400
```

Files saved there include:

- `getprop.txt`
- `partitions-by-name.txt`
- `fastboot-getvar-all.txt`
- `fastboot-oem-device-info.txt`
- `uname-a.txt`
- `proc-version.txt`
- `mount.txt`
- `df-h.txt`
- `dumpsys-battery.txt`
- `critical-block-permissions.txt`
- `stock-rom-links.txt`
- `MANIFEST.txt` with SHA256 hashes

`/proc/partitions` could not be read from normal Android: permission denied.

## Recovery used for partition backup

Downloaded and temporarily booted on 2026-05-05:

```text
D:\projects\pocox3\recoveries\twrp-3.7.1_12-1-surya-19.06.img
```

Source URL:

```text
https://sourceforge.net/projects/surya-aosp/files/Recovery/twrp-3.7.1_12-1-surya-19.06.img/download
```

Image details:

- Size: `134217728` bytes
- SHA256: `978C70A7317BC55A204FDA48130C4BF5A958BEA36F83211416F9FA1FFBF31ABE`

Boot command used:

```powershell
adb reboot bootloader
fastboot boot .\recoveries\twrp-3.7.1_12-1-surya-19.06.img
```

Result:

```text
fastboot boot: OKAY
adb devices: <device-serial> recovery product:surya model:POCO_X3 device:surya
adb shell id: uid=0(root)
```

This was temporary boot only. Recovery was not flashed permanently.

## Partition backups completed

Critical unique partitions saved under:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400\critical-partitions
```

Files and sizes:

- `persist.img` - `33554432` bytes
- `modemst1.img` - `2097152` bytes
- `modemst2.img` - `2097152` bytes
- `fsg.img` - `10485760` bytes
- `fsc.img` - `131072` bytes
- `bluetooth.img` - `1048576` bytes

Additional convenience partitions saved under:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400\extra-partitions
```

Files and sizes:

- `boot.img` - `134217728` bytes
- `recovery.img` - `134217728` bytes
- `dtbo.img` - `25165824` bytes
- `vbmeta.img` - `65536` bytes
- `vbmeta_system.img` - `65536` bytes
- `modem.img` - `268435456` bytes

Dump method:

```powershell
cmd.exe /c "adb exec-out cat /dev/block/bootdevice/by-name/<partition> > ""<output.img>"""
```

Important note: an initial attempt with `adb exec-out dd ...` produced files 79-80 bytes too large because `dd` statistics leaked into the output stream. Those files were overwritten with clean `cat` dumps whose sizes match fastboot partition sizes exactly.

Hash manifest:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400\MANIFEST.txt
```

Size list:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400\partition-image-sizes.txt
```

## Stock ROM link

Current stock firmware identified from the device:

- Device: POCO X3 NFC
- Product: `surya_global`
- Codename: `surya`
- Model: `M2007J20CG`
- Android: `12`
- MIUI: `V14.0.2.0.SJGMIXM`

Official Xiaomi URLs checked with HTTP HEAD on 2026-05-05:

- Fastboot ROM: `https://bigota.d.miui.com/V14.0.2.0.SJGMIXM/surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz`
  - Expected size: `4751780488` bytes
  - Expected MD5 from filename/index lookup: `5c97f3fb79e7100c23c46e4a57eca73f`
- Recovery ROM: `https://bigota.d.miui.com/V14.0.2.0.SJGMIXM/miui_SURYAGlobal_V14.0.2.0.SJGMIXM_9aaad01ef3_12.0.zip`
  - Expected size: `2874899214` bytes
  - Expected MD5 from filename/index lookup: `9aaad01ef31ebf6817b2668ce5128fc8`

A partial fastboot ROM download exists:

```text
D:\projects\pocox3\firmware\surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz
```

At the last check it was only `48234496` bytes, so it is incomplete. Resume later with:

```powershell
curl.exe -L --fail --continue-at - --output .\firmware\surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz https://bigota.d.miui.com/V14.0.2.0.SJGMIXM/surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz
```

## Ubuntu Touch preparation

The user wants to try Ubuntu Touch first.

Important official requirement from the UBports forum guide for Xiaomi POCO X3 NFC / X3:

- Ubuntu Touch for `surya` / `karna` is based on Halium 10 and requires Android 10 base firmware before flashing Ubuntu Touch.
- Current phone firmware is Android 12, so do not run UBports Installer directly from current `V14.0.2.0.SJGMIXM`.
- For this confirmed Global POCO X3 NFC `surya`, the required Android 10 fastboot firmware is `V12.0.9.0.QJGMIXM`.
- Installing/downgrading will wipe user data.

Official guide references:

- `https://forums.ubports.com/topic/10392/ubuntu-touch-installation-guide-for-xiaomi-poco-x3-nfc-x3/1`
- `https://ubports.com/ubports-installer`
- `https://docs.ubports.com/en/latest/userguide/install.html`

Android 10 fastboot ROM checked with HTTP HEAD on 2026-05-05:

```text
https://bigota.d.miui.com/V12.0.9.0.QJGMIXM/surya_global_images_V12.0.9.0.QJGMIXM_20210508.0000.00_10.0_global_1b411d7477.tgz
```

Expected:

- Size: `4813584355` bytes
- MD5 from XM Firmware Updater page: `1b411d7477e2f1e3c45ae20037ba8808`

UBports Installer downloaded:

```text
D:\projects\pocox3\installers\ubports-installer_0.11.2_win_x64.exe
```

Installer details:

- Size: `90978925` bytes
- SHA256: `E8CB3B8835A88CAD08EEBB3BD567F97D16CBEFC4BF1AC5CFB2123905CEA4B225`
- SHA256 file saved next to it.

Recommended install sequence:

1. Download Android 10 fastboot ROM `V12.0.9.0.QJGMIXM`.
2. Extract it.
3. Flash Android 10 base firmware with the fastboot ROM script or MiFlash using a wipe mode, never relock bootloader.
4. Boot/check Android 10 base if needed.
5. Run UBports Installer.
6. Put phone in fastboot mode.
7. In UBports Installer choose Xiaomi POCO X3 NFC / X3 (`surya`), stable channel unless user wants otherwise, and for first install enable `Bootstrap` and `Wipe Userdata`.

Do not proceed with downgrade/flash unless the user explicitly confirms they are ready for a wipe.

## Ubuntu Touch installation result

On 2026-05-05 the Android 10 base firmware was flashed successfully before Ubuntu Touch:

```text
D:\projects\pocox3\surya_global_images_V12.0.9.0.QJGMIXM_20210508.0000.00_10.0_global_1b411d7477.tgz
```

Archive verification:

- Size: `4813584355` bytes
- MD5: `1B411D7477E2F1E3C45AE20037BA8808`
- SHA256: `2B797845C638DD5615FA45AB4FA968E65D10C7D34AAF56E2D210EF8722671C27`

Extracted to:

```text
D:\projects\pocox3\firmware\android10-base\surya_global_images_V12.0.9.0.QJGMIXM_20210508.0000.00_10.0_global
```

Script used:

```text
flash_all.bat
```

Important: `flash_all_lock.bat` was inspected and intentionally not used because it locks the bootloader. `flash_all.bat` completed successfully and rebooted the phone.

After downgrade, UBports Installer was launched:

```text
D:\projects\pocox3\installers\ubports-installer_0.11.2_win_x64.exe
```

During install, the device appeared over ADB as recovery:

```text
<device-serial> recovery product:lineage_surya model:M2007J20CG device:surya
adb shell id: uid=0(root)
ro.product.device: surya
ro.product.name: lineage_surya
ro.build.version.release: 10
```

The user then reported that Ubuntu Touch booted successfully.

Post-boot USB state observed from Windows:

- `adb devices`: empty
- `fastboot devices`: empty
- Windows PnP: `USB -устройство MTP`, `USB\VID_2717&PID_FF20\<device-serial>`

This is acceptable for normal Ubuntu Touch boot. Future server work should configure Ubuntu Touch developer mode/SSH rather than assuming ADB is available.

Next likely steps for Ubuntu Touch server exploration:

1. Complete initial Ubuntu Touch setup on the phone.
2. Connect to Wi-Fi.
3. Enable developer mode / SSH access if available in UT settings.
4. Find device IP from phone UI/router.
5. Connect from PC via SSH or use UT Terminal app.
6. Inspect `uname -a`, `lsb_release -a`, rootfs layout, writable user area, and package/container options.

## SSH access on Ubuntu Touch

On 2026-05-05 developer mode was enabled by the user. ADB then became available as user `phablet`.

Observed system:

- User: `phablet`
- Hostname: `ubuntu-phablet`
- Ubuntu base: `Ubuntu 24.04.4 LTS`
- Kernel: `Linux ubuntu-phablet 4.14.221-perf+ #1 SMP PREEMPT Sat Jan 17 13:09:06 UTC 2026 aarch64`
- Wi-Fi IP at setup time: `<phone-lan-ip-old>`

SSH setup:

```powershell
adb shell "printf '%s\n' '<password>' | sudo -S systemctl enable --now ssh"
```

The user provided the sudo password interactively in chat for this session only. Do not persist it in notes.

Result:

```text
ssh.service active
LISTEN 0.0.0.0:22
LISTEN [::]:22
```

Password login over SSH was disabled; the server returned `Permission denied (publickey)`. A local Windows public key was installed:

```text
C:\Users\<windows-user>\.ssh\<private-key-name>.pub
```

Installed into:

```text
/home/phablet/.ssh/authorized_keys
```

Working SSH command from PC:

```powershell
ssh -i $env:USERPROFILE\.ssh\<private-key-name> -o IdentitiesOnly=yes phablet@<phone-lan-ip-old>
```

If IP changes, get it with:

```powershell
adb shell "ip -br addr show wlan0"
```

## Xray / VLESS setup

On 2026-05-05 Xray-core was installed as a VLESS-compatible proxy engine.

Source:

- Official project: `https://github.com/XTLS/Xray-core`
- Official release asset used: `https://github.com/XTLS/Xray-core/releases/download/v26.3.27/Xray-linux-arm64-v8a.zip`

Local PC files:

```text
D:\projects\pocox3\vpn\Xray-linux-arm64-v8a.zip
D:\projects\pocox3\vpn\Xray-linux-arm64-v8a.zip.dgst
D:\projects\pocox3\vpn\xray-config-placeholder.json
D:\projects\pocox3\vpn\xray.service
```

Release verification:

- Version: `v26.3.27`
- SHA256: `4D30283AE614E3057F730F67CD088A42BE6FDF91F8639D82CB69E48CDE80413C`
- Hash matched the official `.dgst` file.

Phone install path:

```text
/home/phablet/.local/opt/xray
```

Reason: Ubuntu Touch rootfs is mounted read-only (`/dev/mapper/system on / type ext4 (ro,...)`), so `/opt` and `/usr/local` cannot be used despite directory permissions.

Config path:

```text
/home/phablet/.config/xray/config.json
```

User service:

```text
/home/phablet/.config/systemd/user/xray.service
```

Service status after install:

```text
systemctl --user enable --now xray
xray.service active (running)
```

Current placeholder listeners:

```text
127.0.0.1:10808 SOCKS
127.0.0.1:10809 HTTP
```

Current outbound is `freedom` direct placeholder, not a real VPN/VLESS tunnel yet. To make it a real VLESS client, replace the outbound in `/home/phablet/.config/xray/config.json` with the user's VLESS server details and run:

```powershell
ssh -i $env:USERPROFILE\.ssh\<private-key-name> -o IdentitiesOnly=yes phablet@<phone-lan-ip-old> "systemctl --user restart xray && systemctl --user status xray --no-pager"
```

If the user provides a `vless://...` URI, parse it into Xray JSON. Keep secrets out of `AGENTS.md` and `POCOX3.md`.

Update on 2026-05-05:

- User provided a VLESS URI in chat.
- `/home/phablet/.config/xray/config.json` was replaced with a VLESS over TCP + REALITY config.
- `systemctl --user restart xray` succeeded.
- Syntax check succeeded with `/home/phablet/.local/opt/xray/xray run -test -config /home/phablet/.config/xray/config.json`.
- ADB port forwarding was used for a proxy test:

```powershell
adb forward tcp:10808 tcp:10808
curl.exe --socks5-hostname 127.0.0.1:10808 https://api.ipify.org
```

The proxy test returned the configured remote server IP, so the tunnel is working.

Do not store the user's VLESS URI, UUID, private config, or public key in project notes.

## Ubuntu Touch system proxy

On 2026-05-05 the user asked to set Xray as the system proxy rather than TUN/full routing.

GNOME/Lomiri proxy settings were changed for user `phablet`:

```text
org.gnome.system.proxy mode 'manual'
org.gnome.system.proxy use-same-proxy false
org.gnome.system.proxy.http enabled true
org.gnome.system.proxy.http host '127.0.0.1'
org.gnome.system.proxy.http port 10809
org.gnome.system.proxy.https host '127.0.0.1'
org.gnome.system.proxy.https port 10809
org.gnome.system.proxy.socks host '127.0.0.1'
org.gnome.system.proxy.socks port 10808
```

A user environment file was added:

```text
/home/phablet/.config/environment.d/10-xray-proxy.conf
```

Local source file:

```text
D:\projects\pocox3\vpn\ut-proxy-environment.conf
```

It sets:

```text
http_proxy=http://127.0.0.1:10809/
https_proxy=http://127.0.0.1:10809/
all_proxy=socks5h://127.0.0.1:10808/
```

and uppercase variants plus `no_proxy` for localhost/private LAN ranges.

For the current user systemd session, `systemctl --user set-environment ...` was also run.

Disable proxy with:

```powershell
ssh -i $env:USERPROFILE\.ssh\<private-key-name> -o IdentitiesOnly=yes phablet@<phone-lan-ip-old> "gsettings set org.gnome.system.proxy mode none; rm -f ~/.config/environment.d/10-xray-proxy.conf; systemctl --user unset-environment http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY no_proxy NO_PROXY"
```

Important limitation: this is system/application proxy, not full-device VPN/TUN. Apps that ignore GNOME/Lomiri proxy settings and environment variables may still connect directly. For near-total traffic capture, use `sing-box`/TUN or similar root-level routing.

## Lomiri greeter background

On 2026-05-05 a custom lockscreen background was generated locally and installed.

Local file:

```text
D:\projects\pocox3\vpn\pocox3-lockscreen.png
```

Phone file:

```text
/home/phablet/Pictures/pocox3-lockscreen.png
```

Greeter setting:

```bash
gsettings set com.lomiri.Shell.Greeter background-picture-uri 'file:///home/phablet/Pictures/pocox3-lockscreen.png'
```

Previous value saved on phone:

```text
/home/phablet/.config/pocox3/greeter-background-picture-uri.before
```

Original value was:

```text
file:///usr/share/backgrounds/lomiri-default-background.png
```

Revert:

```bash
gsettings set com.lomiri.Shell.Greeter background-picture-uri 'file:///usr/share/backgrounds/lomiri-default-background.png'
```

## Lomiri greeter Clock.qml modification

On 2026-05-05 the user asked to softly change the lockscreen clock display.

Original file:

```text
/usr/share/lomiri/Greeter/Clock.qml
```

Backups:

```text
D:\projects\pocox3\backups\lomiri-greeter-20260505-151123\Clock.qml
/home/phablet/.config/pocox3/lomiri-greeter-backups/Clock.qml.before
/usr/share/lomiri/Greeter/Clock.qml.pocox3-before
```

Original SHA256:

```text
f014fc0114f2b578ae1dc82bf925cbafc25100a56894e86997490fef648d866f
```

Modified SHA256:

```text
2372300fb1492c65db036c88817c9de60ac022a98c8f07a265a32eb2da14d740
```

Changes:

- `Column.spacing` changed from `units.gu(0.5)` to `units.gu(0.6)`.
- Time label `font.pixelSize` changed from `units.gu(7.5)` to `units.gu(6.8)`.
- Added a small label below the date: `POCO X3 server`.

Rootfs was remounted rw for the edit:

```bash
printf '%s\n' '<password>' | sudo -S mount -o remount,rw /
```

Then returned to read-only:

```bash
printf '%s\n' '<password>' | sudo -S mount -o remount,ro /
```

Do not store the sudo password in notes.

Restarted:

```bash
systemctl --user restart lomiri-full-greeter.service
```

Status was active/running after restart.

Revert command:

```bash
printf '%s\n' '<password>' | sudo -S mount -o remount,rw /
printf '%s\n' '<password>' | sudo -S cp /usr/share/lomiri/Greeter/Clock.qml.pocox3-before /usr/share/lomiri/Greeter/Clock.qml
printf '%s\n' '<password>' | sudo -S chown root:root /usr/share/lomiri/Greeter/Clock.qml
printf '%s\n' '<password>' | sudo -S chmod 644 /usr/share/lomiri/Greeter/Clock.qml
systemctl --user restart lomiri-full-greeter.service
printf '%s\n' '<password>' | sudo -S mount -o remount,ro /
```

## Lomiri greeter status_text experiment

On 2026-05-05 the user wanted the lockscreen status label to show the contents of `/home/phablet/status_text`.

File created:

```text
/home/phablet/status_text
```

Initial content:

```text
hello world
```

Backups before this edit:

```text
D:\projects\pocox3\backups\lomiri-greeter-status-text-20260505-152835\Clock.qml.before-status-text
/usr/share/lomiri/Greeter/Clock.qml.pocox3-before-status-text
```

Implementation:

- Added `property string statusText: "POCO X3 server"`.
- Added `reloadStatusText()` that reads `file:///home/phablet/status_text` via QML `XMLHttpRequest`.
- Added a `Timer` running every 10 seconds while the clock item is visible.
- Changed the status label text to `clock.statusText`.
- Empty or unreadable file falls back to `POCO X3 server`.

After edit:

- `systemctl --user restart lomiri-full-greeter.service` succeeded.
- `/` was remounted back to read-only.
- Journal showed Qt warning that local file reads via XMLHttpRequest are dangerous and may be disabled by default in a future Qt version:

```text
XMLHttpRequest: Using GET on a local file is dangerous and will be disabled by default in a future Qt version.
```

This means the hack currently works but may not be robust long-term. A small local service/provider would be cleaner if this becomes a real feature.

Change status text with:

```bash
echo "new text" > ~/status_text
```

Revert to previous fixed-label version:

```bash
printf '%s\n' '<password>' | sudo -S mount -o remount,rw /
printf '%s\n' '<password>' | sudo -S cp /usr/share/lomiri/Greeter/Clock.qml.pocox3-before-status-text /usr/share/lomiri/Greeter/Clock.qml
printf '%s\n' '<password>' | sudo -S chown root:root /usr/share/lomiri/Greeter/Clock.qml
printf '%s\n' '<password>' | sudo -S chmod 644 /usr/share/lomiri/Greeter/Clock.qml
systemctl --user restart lomiri-full-greeter.service
printf '%s\n' '<password>' | sudo -S mount -o remount,ro /
```

## Lomiri greeter status provider service

The direct `file://` approach did not visibly show `hello world`, so on 2026-05-05 a proper localhost status provider was added.

Local PC source files:

```text
D:\projects\pocox3\vpn\pocox3-status-server.py
D:\projects\pocox3\vpn\pocox3-status-server.service
```

Phone files:

```text
/home/phablet/.local/bin/pocox3-status-server
/home/phablet/.config/systemd/user/pocox3-status-server.service
```

Service:

```bash
systemctl --user enable --now pocox3-status-server.service
```

Endpoint:

```text
http://127.0.0.1:8765/status
```

Reads:

```text
/home/phablet/status_text
```

Fallback:

```text
POCO X3 server
```

Access log:

```text
/home/phablet/.local/share/pocox3-status-server/access.log
```

`Clock.qml` was changed from `file:///home/phablet/status_text` to `http://127.0.0.1:8765/status`, and the success status check was changed to accept HTTP `200`.

Verified:

```bash
wget -qO- http://127.0.0.1:8765/status
```

returned `hello world`.

After restarting `lomiri-full-greeter.service`, the service access log showed Greeter requests:

```text
127.0.0.1 /status 'hello world'
```

This confirms Greeter is calling the local provider. Text updates should appear on the lockscreen within the QML timer interval, currently 10 seconds.

## C status server and updater timer

On 2026-05-05 the user wanted to replace the Python localhost HTTP provider with a very small optimized C server.

Local source files:

```text
D:\projects\pocox3\vpn\pocox3-status-server.c
D:\projects\pocox3\vpn\pocox3-status-updater.sh
D:\projects\pocox3\vpn\pocox3-status-updater.service
D:\projects\pocox3\vpn\pocox3-status-updater.timer
```

Phone files:

```text
/home/phablet/.local/bin/pocox3-status-server
/home/phablet/.local/bin/pocox3-status-updater
/home/phablet/.config/systemd/user/pocox3-status-server.service
/home/phablet/.config/systemd/user/pocox3-status-updater.service
/home/phablet/.config/systemd/user/pocox3-status-updater.timer
```

The old Python script was backed up as:

```text
/home/phablet/.local/bin/pocox3-status-server.py.backup
```

The C server:

- Listens only on `127.0.0.1:8765`.
- Serves plain text from `/home/phablet/status_text`.
- Falls back to `POCO X3 server`.
- Built binary size after `strip`: `66K`.

Status updater:

- Runs every 30 seconds via `systemctl --user` timer.
- Writes:

```text
IP <addr> | SSH <on/off> | Bat <percent> | VPN <on/off>
```

Update: it now writes two lines:

```text
IP <phone-lan-ip-old> | SSH on | Bat 88% | VPN on
RAM 4.14 GB free | Disk 98.00 GB free
```

Refresh/caching behavior:

- Timer runs every 30 seconds.
- RAM value uses `/proc/meminfo` `MemAvailable` and is cached for at least 15 seconds.
- Disk value uses `df -BG /home` and is cached for at least 10 minutes.
- Cache files:

```text
/home/phablet/.cache/pocox3-status/ram
/home/phablet/.cache/pocox3-status/disk
```

Verified endpoint:

```text
IP <phone-lan-ip-old> | SSH on | Bat 88% | VPN on
RAM 4.14 GB free | Disk 98.00 GB free
```

Build notes:

- Phone initially had no compiler.
- Temporarily remounted `/` rw.
- Installed `gcc libc6-dev make` with `--no-install-recommends`.
- Built the C server on-device.
- Initially purged `gcc`, `make`, `libc6-dev` and autoremove/purge removed compiler dependencies.
- Later the user asked to keep the compiler installed for future work, so `gcc`, `make`, and `libc6-dev` were installed again and should be considered intentionally present.
- Runtime libs `libgcc-s1`, `libstdc++6`, `libgomp1`, and `gcc-14-base` were upgraded by apt and remain upgraded.

Important current state:

- `/` could not be remounted ro after apt because old deleted runtime libraries are still mapped by running processes.
- Current rootfs options remained `rw,relatime,errors=remount-ro,data=ordered`.
- A reboot should release deleted library mappings and restore the usual read-only rootfs state. After reboot, check:

```bash
findmnt -no OPTIONS /
systemctl --user is-active pocox3-status-server.service pocox3-status-updater.timer
wget -qO- http://127.0.0.1:8765/status
```

Compiler/toolchain intentionally installed as of 2026-05-05:

```text
gcc             4:13.2.0-7ubuntu1
libc6-dev:arm64 2.39-0ubuntu8.7
make            4.3-4.1build2
```

Verified after reinstall:

```text
pocox3-status-server.service active
pocox3-status-updater.timer active
xray active
endpoint: IP <phone-lan-ip-old> | SSH on | Bat 88% | VPN on
```

## Lomiri top panel right safe margin

On 2026-05-05 the user noted POCO X3 NFC rounded display corners and the top camera overlapping/visually interfering with the top shade/panel.

Checked:

- No obvious `notch`, `cutout`, `safe area`, `rounded corner`, or inset settings in `gsettings`.
- `/etc/deviceinfo/devices/surya.yaml` has device metadata but no notch/corner safe-area config.
- `/etc/lomiri/devices.conf` only documents orientation/category options.

Implemented a small QML tweak in:

```text
/usr/share/lomiri/Panel/Panel.qml
```

Backups:

```text
D:\projects\pocox3\backups\lomiri-panel-20260505-163934\Panel.qml
/usr/share/lomiri/Panel/Panel.qml.pocox3-before-right-margin
```

Change:

```qml
PanelMenu {
    id: __indicators
    objectName: "indicators"

    anchors {
        top: parent.top
        right: parent.right
        rightMargin: units.dp(20)
    }
}
```

`units.dp(20)` is a 20 density-independent-pixel right margin.

Restarted:

```bash
systemctl --user restart lomiri-full-greeter.service
```

Status after restart:

```text
lomiri-full-greeter.service active
pocox3-status-server.service active
pocox3-status-updater.timer active
xray active
```

Revert:

```bash
printf '%s\n' '<password>' | sudo -S mount -o remount,rw /
printf '%s\n' '<password>' | sudo -S cp /usr/share/lomiri/Panel/Panel.qml.pocox3-before-right-margin /usr/share/lomiri/Panel/Panel.qml
printf '%s\n' '<password>' | sudo -S chown root:root /usr/share/lomiri/Panel/Panel.qml
printf '%s\n' '<password>' | sudo -S chmod 644 /usr/share/lomiri/Panel/Panel.qml
systemctl --user restart lomiri-full-greeter.service
```

## Lomiri camera debug overlay

On 2026-05-05 the user wanted to debug a potential safe area under the front camera by drawing a visible red circle in `Panel.qml`.

File:

```text
/usr/share/lomiri/Panel/Panel.qml
```

Backups:

```text
D:\projects\pocox3\backups\lomiri-panel-camera-overlay-20260505-165007\Panel.qml.before-camera-overlay
/usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-overlay
```

Added properties:

```qml
property bool pocox3CameraDebugOverlay: true
property real pocox3CameraDiameter: units.dp(25)
property real pocox3CameraCenterX: width / 2
property real pocox3CameraCenterY: units.dp(22.5)
```

Added red circle inside `panelArea`, just after `panelAreaBackground`:

```qml
Rectangle {
    id: pocox3CameraDebugCircle
    objectName: "pocox3CameraDebugCircle"

    visible: root.pocox3CameraDebugOverlay
    width: root.pocox3CameraDiameter
    height: root.pocox3CameraDiameter
    radius: width / 2
    x: root.pocox3CameraCenterX - width / 2
    y: root.pocox3CameraCenterY - height / 2
    z: 1000
    color: "#d00000"
    opacity: 0.78
    border.color: "white"
    border.width: units.dp(1)
}
```

Restarted:

```bash
systemctl --user restart lomiri-full-greeter.service
```

Status:

```text
lomiri-full-greeter.service active
pocox3-status-server.service active
pocox3-status-updater.timer active
xray active
```

Tuning:

- Move horizontally by changing `pocox3CameraCenterX`.
- Move vertically by changing `pocox3CameraCenterY`.
- Resize by changing `pocox3CameraDiameter`.
- Disable without removing code by setting `pocox3CameraDebugOverlay: false`.

Tuning note from the user: the initial `34dp` circle had a good lower edge but was too large. It was reduced to `23dp`, the center was moved down to `23.5dp` so the lower edge stayed in the same visual place. Then the diameter was increased to `25dp` while keeping the lower edge fixed, so the center moved to `22.5dp`.

Safe area experiments:

- Known-good state with only the debug red circle was saved on 2026-05-05:
  - Local: `D:\projects\pocox3\backups\lomiri-panel-known-good-camera-circle-20260505-173719\Panel.qml.known-good-camera-circle`
  - Local: `D:\projects\pocox3\backups\lomiri-panel-known-good-camera-circle-20260505-173719\IndicatorItem.qml.known-good-stock`
  - Remote: `/usr/share/lomiri/Panel/Panel.qml.pocox3-known-good-camera-circle`
  - Remote: `/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml.pocox3-known-good-camera-circle`
- Active camera properties remain `pocox3CameraDiameter: units.dp(25)` and `pocox3CameraCenterY: units.dp(22.5)`.
- Failed attempt 1 limited `__indicators.overFlowWidth`, which hid icons instead of moving them.
- Failed attempt 2 used `transform: Translate` on indicator delegates, which moved too much of the panel, including the clock.
- Failed attempt 3 modified `IndicatorItem.qml` with a spacer/content offset, but it created a large right-side offset for all elements.
- On 2026-05-05 the files were reverted to the pre-safe-area state using `/usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-safe-area` and `/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml.pocox3-before-camera-spacer`.
- Do not reapply the transform or spacer approaches without a fresh plan.
- Geometry debug with `mapToItem(root, ...)` showed the camera zone crosses the boundary between `ayatana-indicator-messages` and `ayatana-indicator-display`; raw `x` values are misleading because `PanelBar` uses a rotated `Flickable`.
- The "empty icon spacer" attempt was re-applied after the lockscreen keyboard recovered:
  - `IndicatorItem.qml` supports `pocox3LeadingSpacer` and `pocox3TrailingSpacer`.
  - `Panel.qml` sets `pocox3TrailingSpacer: root.pocox3CameraSpacerWidth` only on `ayatana-indicator-display`.
  - Current `pocox3CameraSpacerWidth` is `units.dp(40)`.
  - `__indicators.overFlowWidth` is left at the stock `width - appMenuClear`.
  - There is no delegate `transform: Translate`; the only `transform: Translate` grep hit in `Panel.qml` is the stock `panelArea` slide transform.
  - Screenshot check after changing from `messages` spacer to `display` trailing spacer showed the red camera circle clear, with the display indicator left of the circle and the location indicator right of it.
- Current active state is the empty-icon spacer state:
  - Active panel has `pocox3CameraDebugOverlay`, `pocox3CameraDiameter: units.dp(25)`, `pocox3CameraCenterX`, `pocox3CameraCenterY: units.dp(22.5)`, `pocox3CameraSpacerEnabled: true`, and `pocox3CameraSpacerWidth: units.dp(40)`.
  - `/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml` currently contains the `pocox3LeadingSpacer` / `pocox3TrailingSpacer` support.
  - Fresh pre-retry local backup: `D:\projects\pocox3\backups\lomiri-panel-before-retry-empty-icon-spacer-20260505-194556`.
- Keyboard failure note:
  - During repeated greeter restarts/screencast experiments, `maliit-server` repeatedly lost the Mir socket, then hit systemd rate limiting: `Start request repeated too quickly`.
  - This explains the missing PIN keyboard better than the QML spacer itself.
  - Recovery used: restore known-good panel files, `systemctl --user reset-failed maliit-server.service lomiri-full-greeter.service`, then restart `maliit-server.service` after `lomiri-full-greeter.service` is active.
  - On retry, use this safer sequence: stop `maliit-server`, update QML, reset failed state, restart `lomiri-full-greeter`, wait a few seconds, then start `maliit-server`.
- Screenshot note: capture the real visible panel via the system compositor socket, not the user Mir socket. Working command:
  `mirscreencast --mir-socket-file /run/mir_socket -n 1 -f /home/phablet/shot-system-default.rgba`.
  If capture is black, first run `busctl --system call com.canonical.Unity.Screen /com/canonical/Unity/Screen com.canonical.Unity.Screen setScreenPowerMode si bright 4`.
  The user Mir socket `/run/user/32011/mir_socket_trusted` returned all-zero frames for the visible panel.
- Local backup before the empty-icon spacer attempt: `D:\projects\pocox3\backups\lomiri-panel-camera-empty-icon-spacer-20260505-174057`.
- Remote backup before the empty-icon spacer attempt: `/usr/share/lomiri/Panel/Panel.qml.pocox3-before-empty-icon-spacer` and `/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml.pocox3-before-empty-icon-spacer`.
- Local backup before this safe-area change: `D:\projects\pocox3\backups\lomiri-panel-camera-safe-area-20260505-170801\Panel.qml.before-safe-area`.
- Remote backup before this safe-area change: `/usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-safe-area`.
- Local backup before the gap/wrap change: `D:\projects\pocox3\backups\lomiri-panel-camera-gap-20260505-171204\Panel.qml.before-camera-gap`.
- Remote backup before the gap/wrap change: `/usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-gap`.
- Local backups before the spacer experiment: `D:\projects\pocox3\backups\lomiri-panel-camera-spacer-20260505-172529\Panel.qml.before-camera-spacer` and `D:\projects\pocox3\backups\lomiri-panel-camera-spacer-20260505-172529\IndicatorItem.qml.before-camera-spacer`.
- Remote backups before the spacer experiment: `/usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-spacer` and `/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml.pocox3-before-camera-spacer`.

Revert:

```bash
printf '%s\n' '<password>' | sudo -S mount -o remount,rw /
printf '%s\n' '<password>' | sudo -S cp /usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-overlay /usr/share/lomiri/Panel/Panel.qml
printf '%s\n' '<password>' | sudo -S chown root:root /usr/share/lomiri/Panel/Panel.qml
printf '%s\n' '<password>' | sudo -S chmod 644 /usr/share/lomiri/Panel/Panel.qml
systemctl --user restart lomiri-full-greeter.service
```

## Next connection checks

Ask the user to do one of these, then rerun `adb devices -l` / `fastboot devices -l`:

- If phone is booted into Android:
  - Enable Developer options.
  - Enable USB debugging.
  - Reconnect USB cable.
  - Accept the RSA fingerprint prompt on the phone.
  - Set USB mode to File transfer/MTP if needed.
- If phone is in fastboot:
  - Use Volume Down + Power to enter FASTBOOT.
  - Prefer a USB-A 2.0 port or a different cable/hub if detection is flaky.
  - Confirm Windows Device Manager shows Android Bootloader Interface or similar.

## Backup target

Once device is visible, create a dated folder, for example:

```powershell
New-Item -ItemType Directory -Force .\backups\poco-x3-$(Get-Date -Format yyyyMMdd-HHmmss)
```

Start with non-destructive property capture:

```powershell
adb shell getprop ro.product.device
adb shell getprop ro.product.model
adb shell getprop ro.build.version.incremental
adb shell getprop ro.miui.ui.version.name
adb shell getprop ro.boot.hwversion
adb shell getprop ro.boot.verifiedbootstate
adb shell getprop ro.boot.flash.locked
```

Then capture all props:

```powershell
adb shell getprop > .\device-getprop.txt
adb shell cat /proc/partitions > .\proc-partitions.txt
adb shell ls -l /dev/block/bootdevice/by-name > .\partitions-by-name.txt
```

Reading block devices requires root/recovery access. Normal Android `adb shell` usually cannot dump partitions.

Critical unique partitions to save first when running from custom recovery/root shell:

- `persist`
- `modemst1`
- `modemst2`
- `fsg`
- `fsc`
- `bluetooth`

Example recovery-side commands:

```sh
mkdir -p /sdcard/backup_partitions
dd if=/dev/block/bootdevice/by-name/persist of=/sdcard/backup_partitions/persist.img bs=4M
dd if=/dev/block/bootdevice/by-name/modemst1 of=/sdcard/backup_partitions/modemst1.img bs=4M
dd if=/dev/block/bootdevice/by-name/modemst2 of=/sdcard/backup_partitions/modemst2.img bs=4M
dd if=/dev/block/bootdevice/by-name/fsg of=/sdcard/backup_partitions/fsg.img bs=4M
dd if=/dev/block/bootdevice/by-name/fsc of=/sdcard/backup_partitions/fsc.img bs=4M
dd if=/dev/block/bootdevice/by-name/bluetooth of=/sdcard/backup_partitions/bluetooth.img bs=4M
```

Pull from PC:

```powershell
adb pull /sdcard/backup_partitions .\backup_partitions
```

Avoid streaming binary partition images through old Windows PowerShell redirection (`>`). It can corrupt binary streams. Prefer `adb pull`, `cmd.exe`, Git Bash, or WSL for `adb exec-out`.

## Safety notes

- Do not wipe or flash anything until unique partitions are backed up.
- Do not relock the bootloader while running non-stock firmware.
- Do not publish `persist`, `modemst1`, `modemst2`, `fsg`, or `fsc`; they may contain device-unique data.
- Download and archive the exact stock fastboot ROM matching the device region and MIUI build once those values are known.

## Known-Good Lomiri Safe Area

Saved on 2026-05-05 after the user confirmed the lockscreen, PIN keyboard, and camera safe-area spacer all work.

Active behavior:

- `Panel.qml` keeps the red camera debug circle enabled:
  - `pocox3CameraDiameter: units.dp(25)`
  - `pocox3CameraCenterY: units.dp(22.5)`
- `Panel.qml` enables the safe-area spacer:
  - `pocox3CameraSpacerEnabled: true`
  - `pocox3CameraSpacerWidth: units.dp(40)`
  - `pocox3TrailingSpacer` is applied only when `identifier == "ayatana-indicator-display"`.
- `IndicatorItem.qml` supports `pocox3LeadingSpacer` and `pocox3TrailingSpacer`; `implicitWidth` includes both spacers and `mainItems.anchors.horizontalCenterOffset` keeps the icon content on the correct side.
- Confirmed active after saving: `lomiri-full-greeter.service`, `maliit-server.service`, `pocox3-status-server.service`, `pocox3-status-updater.timer`, and `xray.service`.

Local known-good backup:

```text
D:\projects\pocox3\backups\lomiri-panel-known-good-safe-area-20260505-194839
```

Files in the backup:

- `Panel.qml.known-good-safe-area`
- `IndicatorItem.qml.known-good-safe-area`
- `pocox3-known-good-safe-area.rgba`
- `pocox3-known-good-safe-area.png`
- `pocox3-known-good-safe-area-top.png`
- `SHA256SUMS.txt`

Remote known-good copies:

```text
/usr/share/lomiri/Panel/Panel.qml.pocox3-known-good-safe-area
/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml.pocox3-known-good-safe-area
```

Restore sequence:

```bash
printf '%s\n' '<password>' | sudo -S mount -o remount,rw / || true
systemctl --user stop maliit-server.service || true
printf '%s\n' '<password>' | sudo -S cp /usr/share/lomiri/Panel/Panel.qml.pocox3-known-good-safe-area /usr/share/lomiri/Panel/Panel.qml
printf '%s\n' '<password>' | sudo -S cp /usr/share/lomiri/Panel/Indicators/IndicatorItem.qml.pocox3-known-good-safe-area /usr/share/lomiri/Panel/Indicators/IndicatorItem.qml
printf '%s\n' '<password>' | sudo -S chown root:root /usr/share/lomiri/Panel/Panel.qml /usr/share/lomiri/Panel/Indicators/IndicatorItem.qml
printf '%s\n' '<password>' | sudo -S chmod 644 /usr/share/lomiri/Panel/Panel.qml /usr/share/lomiri/Panel/Indicators/IndicatorItem.qml
systemctl --user reset-failed maliit-server.service lomiri-full-greeter.service
systemctl --user restart lomiri-full-greeter.service
sleep 4
systemctl --user start maliit-server.service
```

## Deep Sleep / RTC Wake Notes

Checked on 2026-05-05 on the live Ubuntu Touch install:

- Kernel: `4.14.221-perf+`.
- Systemd: `255`.
- RTC device: `/dev/rtc0`, sysfs class `rtc0`.
- RTC wakeup is enabled at `/sys/class/rtc/rtc0/device/power/wakeup`.
- `rtcwake` exists at `/usr/sbin/rtcwake`.
- `rtcwake -m show` works with sudo and reported `alarm: off` before testing.
- `rtcwake -m no -s 120` successfully armed a one-shot wake alarm; `rtcwake -m disable` cleared it.

Interpretation:

- During deep sleep/suspend, ordinary Linux userland does not keep running. Services are paused, not merely slowed down.
- Some low-power hardware can still react while suspended: RTC/PMIC alarm, power button, modem, and possibly other kernel wake sources.
- A program cannot execute arbitrary logic inside deep sleep, but it can arrange an RTC alarm before sleep. When the alarm fires, the phone wakes, Linux resumes, and a normal service/timer can run.
- RTC alarms are one-shot in practice; re-arm the next wake after every run.

Useful commands:

```bash
printf '%s\n' '<password>' | sudo -S rtcwake -m show
printf '%s\n' '<password>' | sudo -S rtcwake -m no -s 600
printf '%s\n' '<password>' | sudo -S rtcwake -m disable
cat /sys/class/rtc/rtc0/device/power/wakeup
```

Possible implementation later:

- A root/system service does the short periodic work, updates status, and arms the next RTC alarm with `rtcwake -m no -s 600`.
- Alternatively test a systemd timer with `WakeSystem=true`, but direct `rtcwake` is the more explicit first prototype on this device.

## TASK001 Router / Hotspot / VLESS Notes

User idea in `TASK001.md`: make the phone act as a small Wi-Fi travel-router: connect to upstream Wi-Fi, expose its own hotspot, and choose whether hotspot client traffic goes direct or through VLESS.

Checked on 2026-05-05:

- `iw list` supports concurrent `managed + AP` combinations (`managed <= 2`, `AP <= 2`, total <= 4, channels <= 2), so STA+AP is plausible on this Wi-Fi chip.
- Current upstream interface: `wlan0`, connected to `<upstream-wifi-ssid-1>`; `iw dev wlan0 link` reported frequency `5540.0`.
- NetworkManager exists: `1.46.0`, UBports package.
- `dnsmasq-base` is installed and `/usr/sbin/dnsmasq` exists.
- `hostapd` is not installed, but apt candidate exists: `2:2.10-21ubuntu0.4`.
- `iptables` exists, legacy backend. `nft`/`nftables` not installed.
- IPv4 forwarding currently disabled: `net.ipv4.ip_forward = 0`.
- Xray is a user service and active. It listens on:
  - SOCKS `127.0.0.1:10808`
  - HTTP `127.0.0.1:10809`
  - outbound is VLESS Reality.

Architecture options:

- Fast proof: NetworkManager hotspot / `ipv4.method shared`, but beware it may disrupt the current Wi-Fi SSH.
- Controlled AP: create/manage AP with `hostapd` plus `dnsmasq`, likely on a virtual AP interface such as `ap0`, then NAT with `iptables`.
- Direct mode: enable forwarding and MASQUERADE AP subnet out `wlan0`.
- Simple VPN mode: expose Xray SOCKS/HTTP on AP-side address and configure clients manually.
- Transparent VPN mode: add Xray transparent inbound (`dokodemo-door`/tunnel with `followRedirect`) plus iptables TPROXY/mark routing; test kernel support before relying on it.
- Alternative: install/use `sing-box` for VLESS + TUN/TProxy + routing rules; likely cleaner for full transparent routing, especially DNS/UDP, but needs installation and testing.
- When hotspot/router is active, prevent suspend/deep sleep; otherwise client connections and VPN sessions will pause/drop.

First experiment on 2026-05-05:

- Installed `hostapd`.
- Local scripts/configs are under `D:\projects\pocox3\router-lab`.
- Remote scripts/configs are under `/home/phablet/.local/share/pocox3-router`.
- Tested creating and deleting `ap0` with `iw phy phy0 interface add ap0 type __ap`; it worked without dropping `wlan0`.
- Started direct hotspot with rollback, then confirmed it after SSH/uplink stayed alive.
- Active SSID: `POCOX3-DIRECT`, WPA2 passphrase `<hotspot-passphrase>` as of 2026-05-06.
- AP address: `10.42.23.1/24`, DHCP range `10.42.23.10-10.42.23.100`.
- Uplink: `wlan0`; forwarding enabled; iptables chains `POCOX3_FWD` and `POCOX3_NAT`.
- `hostapd` status: `state=ENABLED`, `channel=6`, `freq=2437`, `bssid=76:15:75:f2:a5:a1`.
- `dnsmasq` is running with `no-resolv` and upstream DNS `1.1.1.1`, `9.9.9.9`.
- Started a user suspend blocker: `systemd-run --user --unit=pocox3-router-power-block powerd-cli active`.
- User connected a real client and confirmed internet works.
- DHCP lease observed: `10.42.23.85`, hostname `<test-client-hostname>`.
- `hostapd_cli -i ap0 all_sta` showed the station as `[AUTH][ASSOC][AUTHORIZED]`.
- iptables counters confirmed real traffic through `POCOX3_FWD` and `POCOX3_NAT MASQUERADE`.
- Therefore first layer is confirmed: Wi-Fi uplink on `wlan0` + hotspot on `ap0` + direct NAT works.

Useful commands:

```bash
printf '%s\n' '<password>' | sudo -S /home/phablet/.local/share/pocox3-router/status-direct.sh
printf '%s\n' '<password>' | sudo -S /home/phablet/.local/share/pocox3-router/stop-direct.sh
printf '%s\n' '<password>' | sudo -S /home/phablet/.local/share/pocox3-router/start-direct.sh
printf '%s\n' '<password>' | sudo -S /home/phablet/.local/share/pocox3-router/confirm-direct.sh
systemctl --user stop pocox3-router-power-block.service
```

Manual proxy experiment on 2026-05-05:

- Added Xray AP-facing inbounds:
  - SOCKS `0.0.0.0:10810`, tag `socks-ap`
  - HTTP `0.0.0.0:10811`, tag `http-ap`
- Xray config backup on phone:
  `/home/phablet/.config/xray/config.json.pocox3-before-ap-proxy-20260505-214412`
- Xray config test passed with `/home/phablet/.local/opt/xray/xray run -test -config /home/phablet/.config/xray/config.json`.
- Xray restarted and is active.
- Added router firewall chain `POCOX3_INPUT`:
  - accepts `tcp/10810,10811` only from `-i ap0 -s 10.42.23.0/24`
  - drops `tcp/10810,10811` from other interfaces.
- Local PC test to `<phone-lan-ip-old>:10811` timed out, so the AP proxy is not exposed through upstream Wi-Fi.
- Existing local HTTP proxy `127.0.0.1:10809` returned the VLESS server IP via `api.ipify.org`, confirming outbound still works.
- User configured Google Pixel 8 Wi-Fi manual HTTP proxy for `POCOX3-DIRECT`:
  - hostname `10.42.23.1`
  - port `10811`
- User confirmed it works.
- Therefore second layer is confirmed: hotspot clients can use manual HTTP proxy through Xray/VLESS.
- Next likely phase: transparent proxy so clients do not need manual HTTP/SOCKS settings.

Transparent TCP experiment on 2026-05-05:

- Added Xray inbound:
  - tag `transparent-tcp-ap`
  - protocol `dokodemo-door`
  - listen `0.0.0.0`
  - port `12345`
  - settings `network=tcp`, `followRedirect=true`
- Xray config backup:
  `/home/phablet/.config/xray/config.json.pocox3-before-transparent-tcp-20260505-215623`
- Added scripts in `/home/phablet/.local/share/pocox3-router` and local `router-lab`:
  - `start-transparent-tcp.sh`
  - `stop-transparent-tcp.sh`
  - `status-transparent-tcp.sh`
  - `start-block-quic.sh`
  - `stop-block-quic.sh`
- Enabled nat chain `POCOX3_TPROXY_TCP` from `PREROUTING -i ap0 -s 10.42.23.0/24 -p tcp`, excluding private/local/multicast destination ranges, then `REDIRECT --to-ports 12345`.
- Updated `POCOX3_INPUT` protection to include `12345` alongside `10810,10811`; PC-to-`<phone-lan-ip-old>:12345` timed out and DROP counter increased.
- Enabled `udp/443` REJECT at the top of `POCOX3_FWD` to force browser QUIC/HTTP3 fallback to TCP.
- Counters in `POCOX3_TPROXY_TCP` started increasing.
- User confirmed on Pixel 8: manual proxy disabled (`Proxy -> None`) and `https://api.ipify.org` still shows `<vpn-external-ip>`.
- Therefore transparent TCP via Xray/VLESS works for normal TCP web traffic.
- Final counters after confirmation: `POCOX3_TPROXY_TCP` REDIRECT had traffic; `POCOX3_INPUT` had AP-side ACCEPT traffic for `10810,10811,12345` and external DROP counts.
- Limitation: TCP-only transparent proxy. DNS is still direct through `dnsmasq`; UDP except blocked QUIC is still direct NAT.

Split routing lists added on 2026-05-05:

- Rule files:
  - `/home/phablet/.local/share/pocox3-router/rules/default-policy.txt`
  - `/home/phablet/.local/share/pocox3-router/rules/direct-domains.txt`
  - `/home/phablet/.local/share/pocox3-router/rules/vpn-domains.txt`
  - `/home/phablet/.local/share/pocox3-router/rules/direct-ips.txt`
  - `/home/phablet/.local/share/pocox3-router/rules/vpn-ips.txt`
- Scripts:
  - `/home/phablet/.local/share/pocox3-router/apply-routing-rules.sh`
  - `/home/phablet/.local/share/pocox3-router/status-routing-rules.sh`
- Current default policy: `vpn`.
- Script adds/maintains Xray outbound `direct` (`freedom`) and managed routing rules with `ruleTag` prefix `pocox3-`.
- Routing `domainStrategy`: `IPIfNonMatch`.
- Managed order:
  1. `geoip:private` -> `direct`
  2. direct domains
  3. direct IPs
  4. VPN domains
  5. VPN IPs
  6. default catchall -> `vless-reality-out` or `direct`
- Canary currently active: `domain:ifconfig.me` in `direct-domains.txt`.
- Canary test result: through local Xray HTTP proxy, `ifconfig.me` now shows direct uplink IP `<direct-uplink-ip>`; `api.ipify.org` still shows VPN IP `<vpn-external-ip>`.

UDP TPROXY experiment on 2026-05-05:

- Kernel accepted test `TPROXY` rules for both TCP and UDP in the mangle table.
- Added Xray inbound:
  - tag `transparent-udp-ap`
  - protocol `dokodemo-door`
  - listen `0.0.0.0`
  - port `12346`
  - settings `network=udp`, `followRedirect=true`
- Xray config backup:
  `/home/phablet/.config/xray/config.json.pocox3-before-transparent-udp-20260505-221450`
- Added scripts:
  - `start-transparent-udp.sh`
  - `stop-transparent-udp.sh`
  - `status-transparent-udp.sh`
- Enabled:
  - `ip rule` fwmark `0x1/0x1` table `100`
  - table `100`: `local default dev lo`
  - mangle chain `POCOX3_TPROXY_UDP`
  - `PREROUTING -i ap0 -s 10.42.23.0/24 -p udp -> POCOX3_TPROXY_UDP`
  - local/private/multicast ranges `RETURN`
  - remaining UDP `TPROXY --on-port 12346 --tproxy-mark 0x1/0x1`
  - input protection for `udp/12346`
- Removed previous `udp/443` QUIC block after enabling UDP TPROXY.
- Current UDP counters stayed at zero during passive observation; likely because Pixel was mostly using TCP and DNS to router is excluded/private.
- DNS note: client DNS to `10.42.23.1:53` is handled by `dnsmasq`; upstream DNS from dnsmasq is local OUTPUT and still direct. For DNS-over-VPN, implement Xray DNS/DoH proxy or move to sing-box/TUN.

Router rules web UI added on 2026-05-05:

- Local source:
  - `D:\projects\pocox3\router-lab\pocox3-router-ui.c`
  - `D:\projects\pocox3\router-lab\pocox3-router-ui.service`
- Remote:
  - `/home/phablet/.local/share/pocox3-router/pocox3-router-ui.c`
  - `/home/phablet/.local/bin/pocox3-router-ui`
  - `/home/phablet/.config/systemd/user/pocox3-router-ui.service`
- Built on phone with:
  `cc -std=c11 -O2 -Wall -Wextra -o /home/phablet/.local/bin/pocox3-router-ui /home/phablet/.local/share/pocox3-router/pocox3-router-ui.c`
- Enabled with user systemd:
  `systemctl --user enable --now pocox3-router-ui.service`
- Listens on `0.0.0.0:8790`.
- URLs:
  - `http://10.42.23.1:8790`
  - `http://127.0.0.1:8790`
- Auth:
  - username `admin`
  - password `<router-ui-password>`
- Initially used browser-triggered HTTP Basic Auth. On 2026-05-05 it was changed to a normal HTML login form because Ubuntu Touch's built-in browser could not type into the Basic Auth modal reliably.
- Current auth behavior:
  - `/login` serves a username/password HTML form.
  - Successful POST to `/login` sets an HttpOnly `pocox3_router_session` cookie.
  - `/logout` clears the cookie.
  - Explicit Basic Auth header is still accepted as a technical fallback, but unauthenticated browser requests now get the login page rather than a Basic modal.
- UI edits all five rule files and supports `Save only` and `Save & Apply`.
- `Save & Apply` runs `/home/phablet/.local/share/pocox3-router/apply-routing-rules.sh`.
- UI creates backups under `/home/phablet/.local/share/pocox3-router/rules/backups`.
- Tests passed:
  - unauthenticated `/` returns the HTML login form;
  - POST `/login` sets a cookie;
  - authenticated `/status` and `/` work with the cookie;
  - explicit Basic Auth header still works for `/status`;
  - `Save only` created backup;
  - `Save & Apply` returned `Configuration OK`, `xray` remained active;
  - `pocox3-router-ui.service` remained active.
- Firewall:
  - Current `POCOX3_INPUT` allows `tcp/8790` from `lo`.
  - Allows `tcp/8790` from `ap0 -s 10.42.23.0/24`.
  - Drops other `tcp/8790`.
  - PC test to `<phone-lan-ip-old>:8790` timed out/blocked.
- Updated `router-lab/start-direct.sh` so future hotspot starts include `8790` in protected ports and allow `lo` before the drop rule.

Update on 2026-05-06 after moving the phone to another upstream Wi-Fi network:

- Current phone upstream/SSH IP: `<phone-lan-ip>` on `wlan0`; default route via `<lan-gateway-ip>`.
- Working SSH pattern from the PC:
  `ssh -i $env:USERPROFILE\.ssh\<private-key-name> -o IdentitiesOnly=yes -o BatchMode=yes phablet@<phone-lan-ip>`
- Hotspot passphrase changed to `<hotspot-passphrase>`.
- Local source files updated:
  - `D:\projects\pocox3\router-lab\hostapd.conf`
  - `D:\projects\pocox3\router-lab\start-direct.sh`
- Remote config updated:
  - `/home/phablet/.local/share/pocox3-router/hostapd.conf`
  - backup before passphrase change: `/home/phablet/.local/share/pocox3-router/hostapd.conf.pocox3-before-passphrase-20260506`
- Full router stack was restarted because moving networks/restarting hostapd had left runtime pieces incomplete:
  - `start-direct.sh`
  - `confirm-direct.sh`
  - `start-transparent-tcp.sh`
  - `start-transparent-udp.sh`
- Verified after restart:
  - `ap0` is `UP` with `10.42.23.1/24`.
  - `wlan0` is `UP` with `<phone-lan-ip>/24`.
  - `hostapd` and `dnsmasq` are running; AP logs end with `AP-ENABLED`.
  - `net.ipv4.ip_forward = 1`.
  - `POCOX3_FWD`, `POCOX3_NAT`, and `POCOX3_INPUT` chains are present.
  - `POCOX3_INPUT` allows `tcp/10810,10811,12345,8790` from `lo` and `ap0`/`10.42.23.0/24`, drops those TCP ports from elsewhere, allows `udp/12346` from `ap0`, and drops `udp/12346` from elsewhere.
  - Xray is active and listening on `127.0.0.1:10808`, `127.0.0.1:10809`, `*:10810`, `*:10811`, `*:12345`, and `*:12346`.
  - Transparent TCP status shows `*:12345` listening and `PREROUTING -i ap0` TCP redirect active.
  - Transparent UDP status shows fwmark rule/table `100` active; separate `ss -lnup` check confirms Xray listens on `*:12346`.
  - `pocox3-router-ui.service`, `pocox3-status-server.service`, and `pocox3-status-updater.timer` are active.
  - Router UI responds locally at `http://127.0.0.1:8790`.
  - PC test to upstream LAN `<phone-lan-ip>:8790` timed out/blocked, so UI is not exposed to the external Wi-Fi network.
  - Lockscreen/status endpoint showed: `IP <phone-lan-ip> | SSH on | Bat 83% | VPN on` and `RAM 4.05 GB free | Disk 98.00 GB free`.
- No DHCP lease was present immediately after the passphrase change; clients need to reconnect to `POCOX3-DIRECT` with the new password.

Ubuntu Touch standard Hotspot settings integration notes, checked on 2026-05-06:

- The standard settings page is `/usr/share/lomiri-system-settings/qml-plugins/hotspot/PageComponent.qml`.
- It imports `Lomiri.Connectivity 1.0` and reads/writes:
  - `Connectivity.hotspotEnabled`
  - `Connectivity.hotspotStored`
  - `Connectivity.hotspotSsid`
  - `Connectivity.hotspotPassword`
  - `Connectivity.hotspotAuth`
- The backing D-Bus service is `com.lomiri.connectivity1`, provided by `/usr/libexec/lomiri-indicator-network/lomiri-indicator-network-service`.
- Relevant D-Bus paths/interfaces:
  - `/com/lomiri/connectivity1/NetworkingStatus`, interface `com.lomiri.connectivity1.NetworkingStatus`
  - `/com/lomiri/connectivity1/Private`, interface `com.lomiri.connectivity1.Private`
- Current D-Bus state while our custom AP is running:
  - `HotspotEnabled = false`
  - `HotspotStored = false`
  - `HotspotSsid` default bytes decode to the built-in default, not `POCOX3-DIRECT`
- Current NetworkManager state while our custom AP is running:
  - `wlan0:wifi:connected:<upstream-wifi-ssid-2>`
  - `ap0:wifi:unmanaged`
- Conclusion: standard Settings does not look at raw `hostapd`/`dnsmasq`; it uses the Lomiri connectivity service, which uses NetworkManager hotspot connections. Our AP is outside that control plane.
- Clean integration path: let NetworkManager/Lomiri own hotspot creation, then hook our VLESS/TPROXY/router extras from NetworkManager dispatcher/systemd when the hotspot connection goes up/down.
- Risk: the built-in hotspot path may assume cellular tethering and may try to use `wlan0` directly, which could break the current Wi-Fi uplink. Test only with a rollback path.
- Less clean but feasible integration paths:
  - Patch/replace the Hotspot QML page to call our scripts and read our status.
  - Add a separate Lomiri System Settings plugin/page for `POCO X3 Router`.
  - Implement a custom D-Bus shim only if replacing/patching `com.lomiri.connectivity1` is acceptable; just calling `SetHotspotEnabled` will start NetworkManager's hotspot rather than merely marking our custom AP as enabled.

NetworkManager/Lomiri hotspot integration test on 2026-05-06:

- Installed package version:
  `lomiri-indicator-network 1.1.1+0~20251221182134.1+ubports24.04.1~1.gbpcd5b2a`
- Source branch checked locally during the test: `ubports/24.04-1.x`, commit `cd5b2a23...`, from `https://gitlab.com/ubports/development/core/lomiri-indicator-network`.
- Source findings:
  - `src/indicator/nmofono/hotspot-manager.cpp` reads AP interface with `getprop wifi.tethering.interface`.
  - `HotspotManager::setEnabled(true)` sets `disconnectWifi=true`.
  - `src/indicator/nmofono/wifi/wifi-link-impl.cpp` deactivates active Wi-Fi connections when `disconnectWifi` becomes true.
  - Therefore unmodified Lomiri intentionally disconnects normal Wi-Fi when hotspot is enabled.
- Test scripts added locally and copied to phone:
  - `D:\projects\pocox3\router-lab\start-nm-hotspot-test.sh`
  - `D:\projects\pocox3\router-lab\rollback-nm-hotspot-test.sh`
  - phone copies under `/home/phablet/.local/share/pocox3-router/`
- Safety:
  - Scheduled root rollback timer: `pocox3-nm-hotspot-rollback` for 300 seconds.
- Test behavior:
  - The script stopped the custom `hostapd` stack.
  - Created `ap0` with `iw phy phy0 interface add ap0 type __ap`.
  - Set `setprop wifi.tethering.interface ap0`.
  - Made `ap0` managed by NetworkManager.
  - Created NM connection `POCOX3-DIRECT-NM`:
    - SSID `POCOX3-DIRECT`
    - WPA2 `<hotspot-passphrase>`
    - `802-11-wireless.mode ap`
    - `ipv4.method shared`
    - `ipv4.addresses 10.42.23.1/24`
  - NetworkManager successfully activated the AP on `ap0`.
  - NM spawned shared-mode dnsmasq with DHCP range `10.42.23.10 -- 10.42.23.254`.
  - After `lomiri-indicator-network.service` was restarted to make standard Settings notice the AP, the service set autoconnect false and deactivated both `wlan0` and `ap0`; SSH dropped.
  - Rollback restored `wlan0` to `<upstream-wifi-ssid-2>` and the custom router stack. A first rollback attempt left `ap0` down because a delayed standard-hotspot disable raced with our restart; the rollback script was corrected to sleep after `SetHotspotEnabled false` and not restart Lomiri after restoring custom `hostapd`.
- Final state after manual restoration:
  - `ap0 UP 10.42.23.1/24`
  - `wlan0 UP <phone-lan-ip>/24`
  - `hostapd` pid `10123`
  - custom `dnsmasq` pid `10126`
  - Xray, router UI, status server, status timer active
  - transparent TCP/UDP restored; duplicate UDP `ip rule` was cleaned with stop/start UDP
  - `com.lomiri.connectivity1` again reports `HotspotEnabled=false`, `HotspotStored=false`
- After the test, `router-lab/start-transparent-udp.sh` and the phone copy were made idempotent for `ip rule`: they now delete any existing `fwmark 0x1/0x1 table 100` rules before adding one, preventing duplicate policy rules after repeated starts.
- Conclusion: NetworkManager can technically bring up the AP on `ap0` while `wlan0` exists, but stock Lomiri Connectivity is not usable unchanged for simultaneous upstream Wi-Fi plus hotspot because it deliberately disconnects Wi-Fi when hotspot is enabled. Proper standard-settings integration requires patching `lomiri-indicator-network` behavior or building a separate settings page for our router.

Patched standard Hotspot integration on 2026-05-06:

- Local source clone:
  `D:\projects\pocox3\lomiri-indicator-network-pocox3`
- Local patch:
  `D:\projects\pocox3\patches\lomiri-indicator-network-keep-wlan-on-separate-ap.patch`
- Patched file:
  `D:\projects\pocox3\lomiri-indicator-network-pocox3\src\indicator\nmofono\hotspot-manager.cpp`
- Patch behavior:
  - `lomiri-indicator-network` still disconnects normal Wi-Fi when the hotspot interface is the same as the Wi-Fi interface.
  - It keeps Wi-Fi connected when Android properties report different interfaces, e.g. `wifi.interface=wlan0` and `wifi.tethering.interface=ap0`.
- Remote source/build:
  - `/home/phablet/src/lomiri-indicator-network-pocox3`
  - `/home/phablet/build/lomiri-indicator-network-pocox3`
- Built target:
  `/home/phablet/build/lomiri-indicator-network-pocox3/src/indicator/lomiri-indicator-network-service`
- Installed patched binary:
  `/usr/libexec/lomiri-indicator-network/lomiri-indicator-network-service`
- Backup of original installed binary:
  `/usr/libexec/lomiri-indicator-network/lomiri-indicator-network-service.pocox3-before-keep-wlan-20260506`
- SHA256:
  - original installed binary: `f027be737f5a7f9b5e347cc13ece5f6a869c69ff6817de9c356f29194fe981d6`
  - patched installed binary: `0f6dceca3490838668d38e511a3622d15ea0af4af7681b1a12adfa0c007bf2d4`
- Build notes:
  - `git diff --check` passed locally.
  - Phone build succeeded with warnings only.
  - Build deps temporarily replaced the Ubuntu Touch GLES Qt stack; this was restored after the patch install.

Current standard-Hotspot router mode after patch:

- Standard Settings / Lomiri Connectivity now controls the AP.
- Active upstream:
  - `wlan0: <phone-lan-ip>/24`
  - connection `<upstream-wifi-ssid-2>`
- Active hotspot:
  - `ap0: 10.42.0.1/24`
  - NetworkManager connection `POCOX3-DIRECT`
  - SSID `POCOX3-DIRECT`
  - passphrase `<hotspot-passphrase>`
- D-Bus state:
  - `HotspotEnabled=true`
  - `HotspotStored=true`
- Important address change:
  - In standard Lomiri/NM mode the AP gateway is `10.42.0.1`, not the old custom-hostapd `10.42.23.1`.
  - Trying to persist `ipv4.addresses 10.42.23.1/24` on `POCOX3-DIRECT` did not survive a Lomiri off/on toggle; Lomiri/NM reset the AP back to `10.42.0.1/24`.
  - Router UI from hotspot clients is therefore `http://10.42.0.1:8790` in standard mode.

NetworkManager router extras installed on 2026-05-06:

- New/updated local files:
  - `D:\projects\pocox3\router-lab\start-nm-router-extras.sh`
  - `D:\projects\pocox3\router-lab\stop-nm-router-extras.sh`
  - `D:\projects\pocox3\router-lab\status-nm-router-extras.sh`
  - `D:\projects\pocox3\router-lab\90-pocox3-router-extras.dispatcher`
  - `D:\projects\pocox3\router-lab\test-nm-hotspot-toggle.sh`
  - `D:\projects\pocox3\router-lab\stop-transparent-tcp.sh`
  - `D:\projects\pocox3\router-lab\stop-transparent-udp.sh`
- Remote script copies:
  - `/home/phablet/.local/share/pocox3-router/start-nm-router-extras.sh`
  - `/home/phablet/.local/share/pocox3-router/stop-nm-router-extras.sh`
  - `/home/phablet/.local/share/pocox3-router/status-nm-router-extras.sh`
  - `/home/phablet/.local/share/pocox3-router/test-nm-hotspot-toggle.sh`
- Installed dispatcher:
  `/etc/NetworkManager/dispatcher.d/90-pocox3-router-extras`
- Dispatcher behavior:
  - on `ap0 up` or `dhcp4-change`, starts router extras;
  - on `ap0 pre-down` or `down`, stops router extras.
- Router extras behavior:
  - starts Xray/UI/status user services if needed;
  - derives AP client network dynamically from `ap0` instead of assuming `10.42.23.0/24`;
  - installs `POCOX3_INPUT` protection for TCP `10810,10811,12345,8790` and UDP `12346`;
  - starts transparent TCP and UDP scripts;
  - starts `pocox3-router-power-block`.
- `stop-transparent-tcp.sh` and `stop-transparent-udp.sh` were made more robust: they now remove any PREROUTING jump to their chain, not only a hard-coded `ap0`/`10.42.23.0/24` rule.

Validation after standard-Hotspot patch:

- `test-nm-hotspot-toggle.sh` used the standard D-Bus API:
  - `SetHotspotEnabled false`: `wlan0` stayed connected, `ap0` went down, `HotspotEnabled=false`.
  - `SetHotspotEnabled true`: `wlan0` stayed connected, `ap0` came back as `10.42.0.1/24`, `HotspotEnabled=true`, `HotspotStored=true`.
  - Dispatcher automatically restored firewall and transparent TCP/UDP rules on `ap0`.
- Current status after apt restoration:
  - `ap0:wifi:connected:POCOX3-DIRECT`
  - `wlan0:wifi:connected:<upstream-wifi-ssid-2>`
  - Xray, router UI, status server, status timer active.
  - `POCOX3_INPUT` allows AP clients from `10.42.0.0/24` and drops protected ports from elsewhere.
  - Transparent TCP rule: `PREROUTING -s 10.42.0.0/24 -i ap0 -p tcp -> POCOX3_TPROXY_TCP`.
  - Transparent UDP rule: `PREROUTING -s 10.42.0.0/24 -i ap0 -p udp -> POCOX3_TPROXY_UDP`.
  - PC test to upstream LAN `http://<phone-lan-ip>:8790` timed out, so router UI is still not exposed to the external Wi-Fi network.

Package restoration after building:

- Restored Ubuntu Touch UI packages:
  - `ubuntu-touch`
  - `ubuntu-touch-android9plus`
  - `qtubuntu-android`
  - `libqt5gui5-gles`
  - `libqt5quick5-gles`
  - `qtbase5-gles-dev`
- Compiler/tooling kept:
  - `gcc`
  - `g++`
  - `cmake`
  - `pkg-config`
  - `git`
- `apt-get check` and `dpkg --audit` were clean.
- The patched `lomiri-indicator-network-service` SHA256 stayed `0f6dceca3490838668d38e511a3622d15ea0af4af7681b1a12adfa0c007bf2d4` after package restoration.
- Attempted `mount -o remount,ro /` after apt cleanup, but the kernel returned `mount point is busy`; `/` remains `rw`:
  `/dev/mapper/system ext4 / rw,relatime,errors=remount-ro,data=ordered`.

POCO Router local Lomiri app started on 2026-05-06:

- User chose generated icon concept 4: POCO-style black/yellow phone hotspot icon.
- Original generated image directory:
  `C:\Users\<windows-user>\.codex\generated_images\<generated-image-id>`
- Cropped local icon:
  `D:\projects\pocox3\poco-router-app\poco-router.png`
- Local app files:
  - `D:\projects\pocox3\poco-router-app\Main.qml`
  - `D:\projects\pocox3\poco-router-app\poco-router.desktop`
  - `D:\projects\pocox3\poco-router-app\poco-router.png`
- Phone app files:
  - `/home/phablet/.local/share/poco-router-app/Main.qml`
  - `/home/phablet/.local/share/poco-router-app/poco-router.png`
  - `/home/phablet/.local/share/applications/poco-router.desktop`
- Desktop/App ID:
  - app id visible to `lomiri-app-launch-appids`: `poco-router`
  - launcher name: `POCO Router`
  - icon path: `/home/phablet/.local/share/poco-router-app/poco-router.png`
- Desktop Exec:
  `/usr/bin/qmlscene /home/phablet/.local/share/poco-router-app/Main.qml`
- First UI version:
  - native QML/Lomiri Components app;
  - does not modify the existing web UI;
  - reads status text from `http://127.0.0.1:8765/status`;
  - shows Hotspot state;
  - toggles Hotspot through `Lomiri.Connectivity 1.0`, the same layer standard Settings uses;
  - refreshes status every 15 seconds and has a manual Refresh button.
- Validation:
  - `lomiri-app-launch-appids` lists `poco-router`;
  - `lomiri-app-info poco-router` shows `Name: POCO Router` and the correct icon path;
  - `lomiri-app-launch poco-router` started successfully;
  - user service `lomiri-app-launch--application-legacy--poco-router--.service` is active with main process:
    `/usr/lib/qt5/bin/qmlscene /home/phablet/.local/share/poco-router-app/Main.qml`
  - service log only showed `library "eglSubDriverAndroid.so" not found`, which also appears elsewhere on this UT GLES stack and did not stop the app.

POCO Router app debug checkpoint on 2026-05-06:

- Full state is saved in `D:\projects\pocox3\POCO_ROUTER_APP_STATE.md`.
- The selected v2 icon is visually fixed; screenshots confirmed it no longer appears nested inside another icon.
- The app content is still not visible: all verified screenshots up to `pxrouter.pocox3` `0.1.0` showed the Lomiri splash/loading screen.
- Attempts tried and not solved yet:
  - local `.desktop` + `qmlscene` (`sessionName=Main.qml`);
  - local native/wrapper launch (`sessionName=poco-router`);
  - `webapp-container` wrapper;
  - click package `pocorouter.pocox3` versions `0.1.1` through `0.1.4`;
  - short-id click package `pxrouter.pocox3` `0.1.0`.
- The most recent local source in `D:\projects\pocox3\poco-router-click` is diagnostic `pxrouter.pocox3` `0.1.1`, a simple Qt Widgets full-screen yellow window. It was installed/launched, but SSH to `<phone-lan-ip>` stopped responding before screenshot verification.
- Last observed phone connectivity after that:
  - `ping <phone-lan-ip>`: timeout;
  - `ssh <phone-lan-ip>`: timeout;
  - `adb devices -l`: empty;
  - Windows ARP still had `<phone-lan-ip>` with MAC `<observed-mac-address>`.
- Next step after regaining access: check/stop `lomiri-app-launch--application-click--pxrouter.pocox3_app_0.1.1--.service`, then screenshot through `/run/mir_socket` if it is still running.

Working Ubuntu Touch screenshot recipe:

- Correct Mir socket for real screen captures is `/run/mir_socket`.
- Do not use `/run/user/32011/mir_socket_trusted` for these checks; it captured the wrong compositor/session during earlier experiments.
- If the screen is off, `mirscreencast` may return an all-black or stale-looking capture. Hold display awake first with `powerd-cli display`.
- If the phone is only covered by the greeter/lockscreen shade while already unlocked, hide it with the Lomiri Greeter D-Bus call below. If PIN entry is required, the user must unlock manually first.
- Raw output is `1080x2400` RGBA on this POCO X3 NFC setup. Convert RGBA to BGRA before saving with Windows `System.Drawing`.

Remote capture command pattern:

```bash
name="poco-screenshot-$(date +%Y%m%d-%H%M%S)"
remote="/tmp/$name.rgba"
systemd-run --user --quiet --unit="poco-screenshot-display-$name" -p RuntimeMaxSec=30 powerd-cli display >/dev/null 2>&1 || true
sleep 1
busctl --user call com.lomiri.LomiriGreeter /com/lomiri/LomiriGreeter com.lomiri.LomiriGreeter HideGreeter >/dev/null 2>&1 || true
sleep 1
mirscreencast -m /run/mir_socket -n 1 -f "$remote"
systemctl --user stop "poco-screenshot-display-$name.service" >/dev/null 2>&1 || true
ls -l "$remote"
```

PowerShell end-to-end pattern from the PC:

```powershell
$dir = 'D:\projects\pocox3\screenshots'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$name = 'poco-screenshot-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
$remote = "/tmp/$name.rgba"
$ssh = @('ssh','-i', "$env:USERPROFILE\.ssh\<private-key-name>", '-o','IdentitiesOnly=yes','-o','BatchMode=yes','phablet@<phone-lan-ip>')
$remoteScript = @"
systemd-run --user --quiet --unit=poco-screenshot-display-$name -p RuntimeMaxSec=30 powerd-cli display >/dev/null 2>&1 || true
sleep 1
busctl --user call com.lomiri.LomiriGreeter /com/lomiri/LomiriGreeter com.lomiri.LomiriGreeter HideGreeter >/dev/null 2>&1 || true
sleep 1
mirscreencast -m /run/mir_socket -n 1 -f $remote
systemctl --user stop poco-screenshot-display-$name.service >/dev/null 2>&1 || true
ls -l $remote
"@
& $ssh[0] $ssh[1..($ssh.Count-1)] $remoteScript

$rawPath = Join-Path $dir "$name.rgba"
$pngPath = Join-Path $dir "$name.png"
scp -i "$env:USERPROFILE\.ssh\<private-key-name>" -o IdentitiesOnly=yes -o BatchMode=yes "phablet@<phone-lan-ip>:$remote" $rawPath

$raw = [System.IO.File]::ReadAllBytes($rawPath)
$w = 1080
$h = 2400
if ($raw.Length -ne ($w * $h * 4)) { throw "Unexpected raw size $($raw.Length)" }

$bgra = New-Object byte[] ($raw.Length)
for ($i = 0; $i -lt $raw.Length; $i += 4) {
    $bgra[$i] = $raw[$i + 2]
    $bgra[$i + 1] = $raw[$i + 1]
    $bgra[$i + 2] = $raw[$i]
    $bgra[$i + 3] = $raw[$i + 3]
}

Add-Type -AssemblyName System.Drawing
$bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
$data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
try {
    [System.Runtime.InteropServices.Marshal]::Copy($bgra, 0, $data.Scan0, $bgra.Length)
} finally {
    $bmp.UnlockBits($data)
}
$bmp.Save($pngPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
$pngPath
```
## Wi-Fi missing after reboot: root cause and fix

Date: 2026-05-07.

Symptom after reboot:

- `nmcli general status` showed `WIFI-HW missing`.
- `ip -br link` had no `wlan0`/`ap0`.
- Android container was running, but modem stayed offline:
  - `vendor.peripheral.modem.state = OFFLINE`
  - `init.svc.cnss-daemon = running`
  - `init.svc.vendor.wifi_hal_legacy = running`
- Kernel log repeatedly showed:
  - `firmware modem.mdt: _request_firmware_load: firmware state wait timeout: rc = -2`
  - `subsys-pil-tz 4080000.qcom,mss: modem: Failed to locate modem.mdt(rc:-11)`
  - `Timed-out in wlan_hdd_state_ctrl_param_write`

Investigated whether our hotspot work caused it:

- Temporarily restored stock `/usr/libexec/lomiri-indicator-network/lomiri-indicator-network-service` from `/usr/libexec/lomiri-indicator-network/lomiri-indicator-network-service.pocox3-before-keep-wlan-20260506`.
- Temporarily disabled `/etc/NetworkManager/dispatcher.d/90-pocox3-router-extras`.
- Rebooted. Wi-Fi still came up as `WIFI-HW missing`, so the hotspot patch/dispatcher were not the root cause.

Failed firmware-loader experiments:

- Setting `/sys/module/firmware_class/parameters/path` to `/android/vendor/firmware_mnt/image` and increasing `/sys/class/firmware/timeout` did not fix modem bring-up.
- Copying `modem.*` into `/lib/firmware` did not fix boot. The copied `/lib/firmware` directory was removed.
- A test unit `/etc/systemd/system/pocox3-firmware-loader-setup.service` was created to set timeout/path before `lxc-android-config.service`; it did not fix the issue and was removed.

Actual root cause:

- Host udev had an active firmware stub:

```text
/usr/lib/udev/rules.d/50-firmware.rules
```

- Its content was the Ubuntu `udev` stub:

```text
SUBSYSTEM=="firmware", ACTION=="add", ATTR{loading}="-1"
```

- This races Android `ueventd`. The host rule tells the kernel that userspace firmware loading failed before Android can deliver `modem.mdt`, so modem firmware loading times out. A sibling file already existed:

```text
/usr/lib/udev/rules.d/50-firmware.rules.disabled
```

which strongly indicates this stub is supposed to stay disabled on this Halium/Ubuntu Touch setup.

Fix applied:

```bash
mv /usr/lib/udev/rules.d/50-firmware.rules /usr/lib/udev/rules.d/50-firmware.rules.pocox3-disabled-20260507
udevadm control --reload-rules
```

Then rebooted.

Result after disabling active `50-firmware.rules`:

- `wlan0` appears and is `UP`.
- NetworkManager reports:
  - `WIFI-HW enabled`
  - `WIFI enabled`
  - `CONNECTIVITY full`
- Lomiri Connectivity reports:
  - `Status = 'online'`
  - `WifiEnabled = true`
  - `ModemAvailable = true`
  - `HotspotEnabled = false`
  - `HotspotStored = true`
- The phone connected to upstream Wi-Fi `<upstream-wifi-ssid-1>`.

After confirming the fix, restored the hotspot integration:

- Patched `lomiri-indicator-network-service` active again:
  - active SHA256: `0f6dceca3490838668d38e511a3622d15ea0af4af7681b1a12adfa0c007bf2d4`
  - stock backup SHA256: `f027be737f5a7f9b5e347cc13ece5f6a869c69ff6817de9c356f29194fe981d6`
- `/etc/NetworkManager/dispatcher.d/90-pocox3-router-extras` active again.
- Rebooted again after restoring these files; Wi-Fi still came up normally.

Important future warning:

- If `udev` is reinstalled/upgraded, it may recreate `/usr/lib/udev/rules.d/50-firmware.rules`. If Wi-Fi/modem disappears again with `modem.mdt` timeout, check this first and disable the active stub again.
- Apt history confirms this likely happened during the build-dependency install for `lomiri-indicator-network` on 2026-05-06: installing Qt/Lomiri development packages upgraded `udev`/`systemd` from `255.4-1ubuntu8.12` to `255.4-1ubuntu8.15`, which restored the active firmware stub.
