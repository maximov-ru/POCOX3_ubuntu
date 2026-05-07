#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./test-nm-hotspot-toggle.sh" >&2
    exit 1
fi

BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROLLBACK_SECONDS=${ROLLBACK_SECONDS:-240}

run_as_phablet() {
    uid=$(id -u phablet 2>/dev/null || true)
    if [ -n "$uid" ] && [ -S "/run/user/$uid/bus" ]; then
        sudo -u phablet env \
            XDG_RUNTIME_DIR="/run/user/$uid" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
            "$@"
    fi
}

show_state() {
    label=$1
    echo "--- $label"
    ip -br addr show wlan0 2>/dev/null || true
    ip -br addr show ap0 2>/dev/null || true
    nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev status | grep -E '^(wlan0|ap0):' || true
    run_as_phablet busctl --user get-property \
        com.lomiri.connectivity1 \
        /com/lomiri/connectivity1/NetworkingStatus \
        com.lomiri.connectivity1.NetworkingStatus \
        HotspotEnabled 2>/dev/null || true
    run_as_phablet busctl --user get-property \
        com.lomiri.connectivity1 \
        /com/lomiri/connectivity1/NetworkingStatus \
        com.lomiri.connectivity1.NetworkingStatus \
        HotspotStored 2>/dev/null || true
    iptables -S POCOX3_INPUT 2>/dev/null || true
    iptables -t nat -S PREROUTING 2>/dev/null | grep POCOX3_TPROXY_TCP || true
    iptables -t mangle -S PREROUTING 2>/dev/null | grep POCOX3_TPROXY_UDP || true
}

systemctl stop pocox3-nm-hotspot-rollback.timer pocox3-nm-hotspot-rollback.service >/dev/null 2>&1 || true
systemd-run --quiet --unit=pocox3-nm-hotspot-rollback --on-active="${ROLLBACK_SECONDS}s" \
    "$BASE/rollback-nm-hotspot-test.sh" >/dev/null 2>&1 || true

show_state before-toggle
run_as_phablet busctl --user call \
    com.lomiri.connectivity1 \
    /com/lomiri/connectivity1/Private \
    com.lomiri.connectivity1.Private \
    SetHotspotEnabled b false >/dev/null
sleep 8
show_state after-off

run_as_phablet busctl --user call \
    com.lomiri.connectivity1 \
    /com/lomiri/connectivity1/Private \
    com.lomiri.connectivity1.Private \
    SetHotspotEnabled b true >/dev/null
sleep 12
show_state after-on

systemctl stop pocox3-nm-hotspot-rollback.timer pocox3-nm-hotspot-rollback.service >/dev/null 2>&1 || true
echo "NetworkManager hotspot toggle test completed."
