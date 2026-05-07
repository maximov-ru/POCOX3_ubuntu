#!/bin/sh
set -eu

AP_IF=${AP_IF:-ap0}
INPUT_CHAIN=POCOX3_INPUT

run_as_phablet() {
    uid=$(id -u phablet 2>/dev/null || true)
    if [ "$(id -u)" -eq 0 ] && [ -n "$uid" ] && [ -S "/run/user/$uid/bus" ]; then
        sudo -u phablet env \
            XDG_RUNTIME_DIR="/run/user/$uid" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
            "$@"
    else
        "$@"
    fi
}

echo "--- interfaces"
ip -br addr show "$AP_IF" 2>/dev/null || true
ip -br addr show wlan0 2>/dev/null || true

echo "--- NetworkManager"
nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev status | grep -E "^($AP_IF|wlan0):" || true

echo "--- Lomiri hotspot"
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

echo "--- services"
run_as_phablet systemctl --user is-active xray pocox3-router-ui.service \
    pocox3-status-server.service pocox3-status-updater.timer 2>/dev/null || true

echo "--- input protection"
iptables -S "$INPUT_CHAIN" 2>/dev/null || true
iptables -v -x -L "$INPUT_CHAIN" -n 2>/dev/null || true

echo "--- transparent tcp"
iptables -t nat -S PREROUTING 2>/dev/null | grep POCOX3_TPROXY_TCP || true
iptables -t nat -v -x -L POCOX3_TPROXY_TCP -n 2>/dev/null || true

echo "--- transparent udp"
ip rule show | grep 'fwmark 0x1' || true
ip route show table 100 2>/dev/null || true
iptables -t mangle -S PREROUTING 2>/dev/null | grep POCOX3_TPROXY_UDP || true
iptables -t mangle -v -x -L POCOX3_TPROXY_UDP -n 2>/dev/null || true

echo "--- power block"
run_as_phablet systemctl --user is-active pocox3-router-power-block.service 2>/dev/null || true
