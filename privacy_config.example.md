# privacy_config.md Example

Create a local `privacy_config.md` from this template if you need to keep real device-specific values next to the project.

`privacy_config.md` is ignored by Git and must not be committed.

Store things like:

- phone serials and unique hardware IDs;
- sudo password or other local access passwords;
- hotspot SSID and WPA2 passphrase;
- router UI username/password;
- VLESS URLs, UUIDs, public keys, server addresses, and Xray profile details;
- local Wi-Fi SSIDs and LAN IPs;
- SSH key names and owner-specific filesystem paths;
- MAC addresses and client hostnames seen in local tests.

Use placeholders in public docs and source files instead:

```text
<sudo-password>
<hotspot-passphrase>
<router-ui-password>
<device-serial>
<windows-user>
<private-key-name>
<upstream-wifi-ssid>
<phone-lan-ip>
<vpn-external-ip>
```

