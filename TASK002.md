# TASK002: POCO Router app

Status: planning
Date: 2026-05-07

## Goal

Create a native Ubuntu Touch app named `POCO Router` for managing the phone as a small router/server without needing SSH or the browser UI for ordinary tasks.

The app should control the existing POCO X3 router stack:

- VLESS/Xray VPN.
- Wi-Fi hotspot.
- Split routing lists: what goes through VPN and what goes directly.
- Basic status and diagnostics.

## Product Principles

- The first screen should show the real current state, not just saved settings.
- Common actions should be one tap: VPN on/off, hotspot on/off, apply routing rules.
- Changes that can break connectivity should be reversible and backed up.
- Real VPN URLs, UUIDs, keys, hotspot passwords, device serials, owner paths, and similar private values should be stored only on the phone or in ignored local `privacy_config.md`.
- The app UI should stay unprivileged where possible. Privileged work should be handled by a small local helper/service with a narrow API.
- Existing working scripts and services should be reused instead of rewriting everything at once.

## Main Screen: Overview

Purpose: quick control and status.

Expected widgets:

- VPN status: on/off, selected profile, current external IP if known.
- Hotspot status: on/off, SSID, AP IP, connected client count.
- Uplink status: current Wi-Fi/client IP, internet reachable or not.
- Routing mode: `direct`, `vpn`, or `split`.
- Device status: battery, SSH status, free RAM, free disk.
- Actions:
  - turn VPN on/off;
  - turn hotspot on/off;
  - refresh status;
  - open logs/diagnostics.

Implementation note: the app can initially read the same status text/source used by the lockscreen and later move to a richer JSON endpoint.

## VPN Section

Purpose: manage VLESS/Xray profiles.

Required features:

- Turn VPN on/off.
- Show active VPN profile.
- Store multiple VPN server URLs.
- Select which VPN profile is active.
- Add a new VPN URL from clipboard.
- Paste/edit a VPN URL manually.
- Delete old VPN profiles.
- Rename profiles with friendly labels.
- Validate a profile before applying it.
- Restart Xray after applying a profile.
- Show short connection status and last error.

Useful later features:

- Test profile without making it active.
- Reorder profiles.
- Export/import profiles as a local backup file.
- Show endpoint country/provider label if the user adds it manually.

Data model draft:

- Store profiles in a local private app/backend config file, for example:
  - `/home/phablet/.local/share/pocox3-router/vpn-profiles.json`
- Store active profile id separately, for example:
  - `/home/phablet/.local/share/pocox3-router/active-vpn-profile.txt`
- Generate `/home/phablet/.config/xray/config.json` from the selected profile plus the existing inbounds/routing template.

Open decisions:

- Whether to store the full original `vless://` URL or only parsed JSON fields.
- Whether profile validation should require a live network test or only config syntax validation.

## Routing Lists Section

Purpose: replace the current web UI for direct/vpn lists.

Existing files to manage:

- `/home/phablet/.local/share/pocox3-router/rules/default-policy.txt`
- `/home/phablet/.local/share/pocox3-router/rules/direct-domains.txt`
- `/home/phablet/.local/share/pocox3-router/rules/vpn-domains.txt`
- `/home/phablet/.local/share/pocox3-router/rules/direct-ips.txt`
- `/home/phablet/.local/share/pocox3-router/rules/vpn-ips.txt`

Required features:

- Select default policy: `vpn` or `direct`.
- Edit domains that must go directly.
- Edit domains that must go through VPN.
- Edit IPs/CIDRs that must go directly.
- Edit IPs/CIDRs that must go through VPN.
- Add item from clipboard.
- Delete selected items.
- Save only.
- Save and apply.
- Show validation errors before applying.
- Show output from `apply-routing-rules.sh`.

Useful later features:

- Search/filter inside long lists.
- One item per row editor with enable/disable checkbox.
- Import/export lists.
- Built-in examples for supported syntax.
- Quick toggles for common presets.

## Hotspot Section

Purpose: manage the phone access point.

Required features:

- Turn hotspot on/off.
- Edit SSID.
- Edit WPA2 password.
- Apply and restart hotspot.
- Show current AP interface and IP.
- Show connected clients with MAC, IP, hostname if known.

Existing stack:

- `hostapd` for AP.
- `dnsmasq` for DHCP/DNS.
- `iptables` for NAT/firewall.
- AP interface: `ap0`.
- AP address: `10.42.23.1/24`.

Useful later features:

- Channel selection.
- Band selection if supported.
- DHCP range editor.
- Client block/allow list.
- QR code for Wi-Fi credentials.

Open decisions:

- Keep the current reliable `hostapd` stack as the product path.
- Treat Ubuntu Touch standard Hotspot settings as separate unless we later patch/integrate `lomiri-indicator-network`.

## Diagnostics Section

Purpose: make the device maintainable without SSH for routine checks.

Expected features:

- Service status:
  - Xray.
  - hotspot/router stack.
  - router UI/control helper.
  - status server.
  - SSH.
- Recent logs for each service.
- Current IP addresses and routes.
- Current firewall/routing mode.
- Buttons:
  - restart VPN;
  - restart hotspot;
  - apply routing rules;
  - collect diagnostics bundle.

Safety notes:

- Actions that can cut connectivity should show a confirmation.
- Backend should keep a rollback command or timeout for risky network changes.

## Backend/API Direction

The native app should preferably talk to a local control service instead of running shell commands directly.

Suggested shape:

- A small C service bound to `127.0.0.1`, for example `pocox3-router-control`.
- JSON endpoints for status and actions.
- The service calls existing scripts and returns structured results.
- Privileged actions should be limited to a small allowlist.
- The service should create backups before changing configs.

Possible first API:

```text
GET  /api/status
POST /api/vpn/start
POST /api/vpn/stop
GET  /api/vpn/profiles
POST /api/vpn/profiles
POST /api/vpn/select
DELETE /api/vpn/profiles/<id>

POST /api/hotspot/start
POST /api/hotspot/stop
GET  /api/hotspot/config
POST /api/hotspot/config

GET  /api/rules
POST /api/rules
POST /api/rules/apply

GET  /api/logs/<service>
```

Authentication thoughts:

- For the native app on the phone, local-only access may be enough if bound to `127.0.0.1`.
- If the API is ever exposed to hotspot clients, it needs authentication and CSRF protection.
- Existing web UI password should not become the only protection for privileged local actions.

## Privacy/Public Repo Notes

The public repository should only contain placeholders and examples. Real local values belong in ignored `privacy_config.md`; a public skeleton is available as `privacy_config.example.md`.

Private values include:

- sudo passwords and local access passwords;
- hotspot SSID/passphrase if it is a real deployed network;
- router UI password;
- VLESS URLs, UUIDs, Reality public keys, server names, and server IPs;
- phone serials, MAC addresses, local Wi-Fi SSIDs, LAN IPs, SSH key paths, and owner-specific filesystem paths.

## UI Implementation Direction

Current app is a native Ubuntu Touch click app.

Preferred approach:

- Keep the app native QML/C++.
- Use tabs or a compact section switcher:
  - Overview.
  - VPN.
  - Routing.
  - Hotspot.
  - Diagnostics.
- Use native controls:
  - switches for on/off;
  - list items for VPN profiles and routing entries;
  - text fields for URL/SSID/password;
  - icon buttons for add/delete/refresh/apply;
  - dialogs only for confirmations and errors.

Initial implementation target:

1. Add an Overview screen that reads status from a local endpoint.
2. Add VPN on/off buttons that call the backend.
3. Add Hotspot on/off buttons that call the backend.
4. Add Routing list editor after the backend can read/write/apply rules safely.
5. Add VPN profile editor after the profile storage format is settled.

## Minimal Useful Version

Version `0.3.x` target:

- Overview shows current VPN/hotspot/uplink/device status.
- VPN can be turned on/off.
- Hotspot can be turned on/off.
- Routing rules can still be edited in the existing web UI.

Version `0.4.x` target:

- Native routing list editor replaces the web UI for normal use.
- Save and apply works from the app.

Version `0.5.x` target:

- Native VPN profile manager:
  - add from clipboard;
  - select active server;
  - delete old servers;
  - validate and apply.

Version `0.6.x` target:

- Hotspot settings editor:
  - SSID;
  - password;
  - apply/restart;
  - connected clients.

## Questions To Resolve

- What should be the default routing mode shown to the user: `vpn`, `direct`, or `split`?
- Should the app hide advanced routing syntax by default and expose it in an "advanced" view?
- Should VPN profiles be stored as original `vless://` URLs or parsed fields?
- Should hotspot password changes immediately restart AP, or wait for an explicit Apply button?
- Do we want the app to work only locally on the phone, or also expose control to clients connected to the hotspot?
