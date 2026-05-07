# Router, Hotspot, VPN

Goal from `TASK001.md`: use the phone as a small Wi-Fi router with upstream Wi-Fi plus its own hotspot, and route client traffic direct or through VLESS.

## Direct AP Experiment

Confirmed first layer:

- upstream Wi-Fi on `wlan0`;
- separate AP interface `ap0`;
- DHCP/DNS/NAT direct path worked;
- Pixel 8 connected to `POCOX3-DIRECT` and Internet worked.

Custom direct stack used:

- `hostapd`
- `dnsmasq`
- iptables/NAT
- scripts under `/home/phablet/.local/share/pocox3-router`

Later we moved toward standard NetworkManager/Lomiri integration.

## Standard Hotspot / Lomiri Integration

Problem in stock Lomiri:

- standard Hotspot code disconnects normal Wi-Fi when enabling hotspot;
- that is bad for router mode where `wlan0` should stay connected upstream and `ap0` should serve clients.

Patch built for `lomiri-indicator-network`:

- if hotspot interface is the same as normal Wi-Fi, keep stock behavior;
- if Android properties say upstream `wifi.interface=wlan0` and tethering `wifi.tethering.interface=ap0`, do not disconnect `wlan0`.

Important files:

```text
/usr/libexec/lomiri-indicator-network/lomiri-indicator-network-service
/usr/libexec/lomiri-indicator-network/lomiri-indicator-network-service.pocox3-before-keep-wlan-20260506
```

Active patched SHA256:

```text
0f6dceca3490838668d38e511a3622d15ea0af4af7681b1a12adfa0c007bf2d4
```

Stock backup SHA256:

```text
f027be737f5a7f9b5e347cc13ece5f6a869c69ff6817de9c356f29194fe981d6
```

## Dispatcher / Router Extras

Active dispatcher:

```text
/etc/NetworkManager/dispatcher.d/90-pocox3-router-extras
```

It triggers only for `ap0` `up`, `dhcp4-change`, `pre-down`, and `down`.

Scripts live under:

```text
/home/phablet/.local/share/pocox3-router
```

Main scripts include:

- `start-nm-router-extras.sh`
- `stop-nm-router-extras.sh`
- `apply-routing-rules.py`
- `start-transparent-tcp.sh`
- `start-transparent-udp.sh`
- `start-block-quic.sh`

## Routing Lists

Rules directory:

```text
/home/phablet/.local/share/pocox3-router/rules
```

Known files:

- `default-policy.txt`
- `vpn-domains.txt`
- `vpn-ips.txt`
- `direct-domains.txt`
- `direct-ips.txt`

Web UI for editing lists:

```text
/home/phablet/.local/bin/pocox3-router-ui
/home/phablet/.config/systemd/user/pocox3-router-ui.service
```

Port:

```text
8790
```

Password chosen by user for the web UI was stored only in the service/config on the phone, not in these notes.

## Network Exposure

Router UI was intentionally blocked from the external upstream Wi-Fi side and exposed only as intended for local/router management.

External upstream LAN tests to `<phone-lan-ip>:8790` timed out, which matched the firewall expectation.

## Current Reminder

Hotspot was confirmed not to be the root cause of the 2026-05-07 Wi-Fi failure. See `../WIFI_RECOVERY.md`.
