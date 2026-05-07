#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./start-nm-hotspot-test.sh" >&2
    exit 1
fi

BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
AP_IF=${AP_IF:-ap0}
PHY=${PHY:-phy0}
NM_CON=${NM_CON:-POCOX3-DIRECT-NM}
SSID=${SSID:-POCOX3-DIRECT}
PSK=${PSK:-CHANGE_ME_MIN_8_CHARS}
AP_CIDR=${AP_CIDR:-10.42.23.1/24}
CHANNEL=${CHANNEL:-6}

run_as_phablet() {
    uid=$(id -u phablet 2>/dev/null || true)
    if [ -n "$uid" ] && [ -S "/run/user/$uid/bus" ]; then
        sudo -u phablet env \
            XDG_RUNTIME_DIR="/run/user/$uid" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
            "$@"
    fi
}

"$BASE/stop-transparent-udp.sh" >/dev/null 2>&1 || true
"$BASE/stop-transparent-tcp.sh" >/dev/null 2>&1 || true
"$BASE/stop-direct.sh" quiet >/dev/null 2>&1 || true

nmcli connection down "$NM_CON" >/dev/null 2>&1 || true
nmcli connection delete "$NM_CON" >/dev/null 2>&1 || true

if ! [ -e "/sys/class/net/$AP_IF" ]; then
    iw phy "$PHY" interface add "$AP_IF" type __ap
fi

ip addr flush dev "$AP_IF" >/dev/null 2>&1 || true
ip link set "$AP_IF" up
nmcli device set "$AP_IF" managed yes >/dev/null 2>&1 || true

setprop wifi.tethering.interface "$AP_IF" >/dev/null 2>&1 || true

nmcli connection add type wifi ifname "$AP_IF" con-name "$NM_CON" ssid "$SSID" >/dev/null
nmcli connection modify "$NM_CON" \
    connection.autoconnect no \
    802-11-wireless.mode ap \
    802-11-wireless.band bg \
    802-11-wireless.channel "$CHANNEL" \
    802-11-wireless-security.key-mgmt wpa-psk \
    802-11-wireless-security.psk "$PSK" \
    ipv4.method shared \
    ipv4.addresses "$AP_CIDR" \
    ipv6.method ignore

nmcli connection up "$NM_CON" ifname "$AP_IF"

run_as_phablet systemctl --user restart lomiri-indicator-network.service >/dev/null 2>&1 || true

echo "NetworkManager hotspot test started."
echo "Connection: $NM_CON"
echo "SSID: $SSID"
echo "Passphrase: $PSK"
echo "AP interface: $AP_IF"
