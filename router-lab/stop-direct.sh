#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./stop-direct.sh" >&2
    exit 1
fi

MODE=${1:-}
RUN=/run/pocox3-router
AP_IF=${AP_IF:-ap0}
FWD_CHAIN=POCOX3_FWD
NAT_CHAIN=POCOX3_NAT
INPUT_CHAIN=POCOX3_INPUT

stop_power_block() {
    uid=$(id -u phablet 2>/dev/null || true)
    if [ -n "$uid" ] && [ -S "/run/user/$uid/bus" ] && command -v sudo >/dev/null 2>&1; then
        sudo -u phablet env \
            XDG_RUNTIME_DIR="/run/user/$uid" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
            systemctl --user stop pocox3-router-power-block.service >/dev/null 2>&1 || true
    fi
}

stop_pidfile() {
    pidfile=$1
    name=$2
    if [ -f "$pidfile" ]; then
        pid=$(cat "$pidfile" 2>/dev/null || true)
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null || true
            sleep 1
            kill -9 "$pid" 2>/dev/null || true
        fi
        rm -f "$pidfile"
    elif [ "$MODE" != "quiet" ]; then
        echo "$name pidfile not found"
    fi
}

stop_pidfile "$RUN/dnsmasq.pid" dnsmasq
stop_pidfile "$RUN/hostapd.pid" hostapd
stop_power_block

while iptables -C FORWARD -j "$FWD_CHAIN" 2>/dev/null; do
    iptables -D FORWARD -j "$FWD_CHAIN" || break
done
iptables -F "$FWD_CHAIN" 2>/dev/null || true
iptables -X "$FWD_CHAIN" 2>/dev/null || true

while iptables -t nat -C POSTROUTING -j "$NAT_CHAIN" 2>/dev/null; do
    iptables -t nat -D POSTROUTING -j "$NAT_CHAIN" || break
done
iptables -t nat -F "$NAT_CHAIN" 2>/dev/null || true
iptables -t nat -X "$NAT_CHAIN" 2>/dev/null || true

while iptables -C INPUT -j "$INPUT_CHAIN" 2>/dev/null; do
    iptables -D INPUT -j "$INPUT_CHAIN" || break
done
iptables -F "$INPUT_CHAIN" 2>/dev/null || true
iptables -X "$INPUT_CHAIN" 2>/dev/null || true

if [ -f "$RUN/ip_forward.prev" ]; then
    prev=$(cat "$RUN/ip_forward.prev" 2>/dev/null || echo 0)
    sysctl -w "net.ipv4.ip_forward=$prev" >/dev/null || true
fi

if [ -e "/sys/class/net/$AP_IF" ]; then
    ip link set "$AP_IF" down 2>/dev/null || true
    iw dev "$AP_IF" del 2>/dev/null || ip link delete "$AP_IF" 2>/dev/null || true
fi

systemctl stop pocox3-router-rollback.timer pocox3-router-rollback.service >/dev/null 2>&1 || true
rm -rf "$RUN"

if [ "$MODE" != "quiet" ]; then
    echo "POCOX3 direct hotspot stopped."
fi
