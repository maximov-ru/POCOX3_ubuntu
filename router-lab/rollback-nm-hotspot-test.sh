#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./rollback-nm-hotspot-test.sh" >&2
    exit 1
fi

BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
AP_IF=${AP_IF:-ap0}
UPLINK_IF=${UPLINK_IF:-wlan0}
UPLINK_CON=${UPLINK_CON:-CHANGE_ME_UPLINK_WIFI}
NM_CON=${NM_CON:-POCOX3-DIRECT-NM}

run_as_phablet() {
    uid=$(id -u phablet 2>/dev/null || true)
    if [ -n "$uid" ] && [ -S "/run/user/$uid/bus" ]; then
        sudo -u phablet env \
            XDG_RUNTIME_DIR="/run/user/$uid" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
            "$@"
    fi
}

run_as_phablet busctl --user call \
    com.lomiri.connectivity1 \
    /com/lomiri/connectivity1/Private \
    com.lomiri.connectivity1.Private \
    SetHotspotEnabled b false >/dev/null 2>&1 || true
sleep 3

nmcli connection down "$NM_CON" >/dev/null 2>&1 || true
nmcli connection delete "$NM_CON" >/dev/null 2>&1 || true

setprop wifi.tethering.interface "" >/dev/null 2>&1 || true

nmcli device set "$AP_IF" managed no >/dev/null 2>&1 || true
if [ -e "/sys/class/net/$AP_IF" ]; then
    ip link set "$AP_IF" down 2>/dev/null || true
    iw dev "$AP_IF" del 2>/dev/null || ip link delete "$AP_IF" 2>/dev/null || true
fi

nmcli connection up "$UPLINK_CON" ifname "$UPLINK_IF" >/dev/null 2>&1 || true

"$BASE/start-direct.sh"
"$BASE/confirm-direct.sh" >/dev/null 2>&1 || true
"$BASE/start-transparent-tcp.sh" >/dev/null 2>&1 || true
"$BASE/start-transparent-udp.sh" >/dev/null 2>&1 || true

echo "Rolled back to custom POCOX3 router stack."
