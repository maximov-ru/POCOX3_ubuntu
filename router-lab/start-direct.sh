#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./start-direct.sh" >&2
    exit 1
fi

BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RUN=/run/pocox3-router
LOG=/var/log/pocox3-router
AP_IF=${AP_IF:-ap0}
PHY=${PHY:-phy0}
UPLINK_IF=${UPLINK_IF:-wlan0}
AP_ADDR=${AP_ADDR:-10.42.23.1}
AP_CIDR=${AP_CIDR:-10.42.23.1/24}
AP_NET=${AP_NET:-10.42.23.0/24}
FWD_CHAIN=POCOX3_FWD
NAT_CHAIN=POCOX3_NAT
INPUT_CHAIN=POCOX3_INPUT
ROLLBACK_SECONDS=${ROLLBACK_SECONDS:-180}
PROXY_PORTS=${PROXY_PORTS:-10810,10811,12345,8790}

start_power_block() {
    uid=$(id -u phablet 2>/dev/null || true)
    if [ -n "$uid" ] && [ -S "/run/user/$uid/bus" ] && command -v sudo >/dev/null 2>&1; then
        sudo -u phablet env \
            XDG_RUNTIME_DIR="/run/user/$uid" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
            systemd-run --user --quiet --unit=pocox3-router-power-block powerd-cli active >/dev/null 2>&1 || true
    fi
}

"$BASE/stop-direct.sh" quiet || true

mkdir -p "$RUN" "$LOG" /run/hostapd
chmod 755 /run/hostapd

cat /proc/sys/net/ipv4/ip_forward > "$RUN/ip_forward.prev"

iw phy "$PHY" interface add "$AP_IF" type __ap
nmcli device set "$AP_IF" managed no >/dev/null 2>&1 || true
ip addr add "$AP_CIDR" dev "$AP_IF"
ip link set "$AP_IF" up

sysctl -w net.ipv4.ip_forward=1 >/dev/null

iptables -N "$FWD_CHAIN" 2>/dev/null || true
iptables -F "$FWD_CHAIN"
iptables -C FORWARD -j "$FWD_CHAIN" 2>/dev/null || iptables -I FORWARD 1 -j "$FWD_CHAIN"
iptables -A "$FWD_CHAIN" -i "$AP_IF" -o "$UPLINK_IF" -j ACCEPT
iptables -A "$FWD_CHAIN" -i "$UPLINK_IF" -o "$AP_IF" -m state --state RELATED,ESTABLISHED -j ACCEPT

iptables -t nat -N "$NAT_CHAIN" 2>/dev/null || true
iptables -t nat -F "$NAT_CHAIN"
iptables -t nat -C POSTROUTING -j "$NAT_CHAIN" 2>/dev/null || iptables -t nat -I POSTROUTING 1 -j "$NAT_CHAIN"
iptables -t nat -A "$NAT_CHAIN" -s "$AP_NET" -o "$UPLINK_IF" -j MASQUERADE

iptables -N "$INPUT_CHAIN" 2>/dev/null || true
iptables -F "$INPUT_CHAIN"
iptables -C INPUT -j "$INPUT_CHAIN" 2>/dev/null || iptables -I INPUT 1 -j "$INPUT_CHAIN"
iptables -A "$INPUT_CHAIN" -i lo -p tcp -m multiport --dports "$PROXY_PORTS" -j ACCEPT
iptables -A "$INPUT_CHAIN" -i "$AP_IF" -s "$AP_NET" -p tcp -m multiport --dports "$PROXY_PORTS" -j ACCEPT
iptables -A "$INPUT_CHAIN" -p tcp -m multiport --dports "$PROXY_PORTS" -j DROP

hostapd -B -P "$RUN/hostapd.pid" -f "$LOG/hostapd.log" "$BASE/hostapd.conf"
dnsmasq --conf-file="$BASE/dnsmasq.conf" \
    --pid-file="$RUN/dnsmasq.pid" \
    --dhcp-leasefile="$RUN/dnsmasq.leases" \
    --log-facility="$LOG/dnsmasq.log"

start_power_block

rm -f "$RUN/confirmed"
if command -v systemd-run >/dev/null 2>&1; then
    systemd-run --quiet --unit=pocox3-router-rollback --on-active="${ROLLBACK_SECONDS}s" "$BASE/rollback-direct.sh" >/dev/null 2>&1 || true
fi

cat <<EOF
POCOX3 direct hotspot started.
SSID: POCOX3-DIRECT
Passphrase: see hostapd.conf or local privacy_config.md
AP address: $AP_ADDR
DHCP range: 10.42.23.10-10.42.23.100
Rollback: ${ROLLBACK_SECONDS}s unless confirm-direct.sh is run.
EOF
