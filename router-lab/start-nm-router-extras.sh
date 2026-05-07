#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./start-nm-router-extras.sh" >&2
    exit 1
fi

BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
AP_IF=${AP_IF:-ap0}
AP_NET=${AP_NET:-}
INPUT_CHAIN=POCOX3_INPUT
PROXY_PORTS=${PROXY_PORTS:-10810,10811,12345,8790}
UDP_PROXY_PORT=${UDP_PROXY_PORT:-12346}

derive_ap_net() {
    cidr=$(ip -4 -o addr show dev "$AP_IF" scope global 2>/dev/null | awk 'NR == 1 { print $4 }')
    [ -n "$cidr" ] || return 0
    addr=${cidr%/*}
    prefix=${cidr#*/}
    [ "$prefix" != "$cidr" ] || return 0

    case "$prefix" in
        24)
            old_ifs=$IFS
            IFS=.
            set -- $addr
            IFS=$old_ifs
            [ "$#" -eq 4 ] || return 0
            echo "$1.$2.$3.0/24"
            ;;
    esac
}

run_as_phablet() {
    uid=$(id -u phablet 2>/dev/null || true)
    if [ -n "$uid" ] && [ -S "/run/user/$uid/bus" ]; then
        sudo -u phablet env \
            XDG_RUNTIME_DIR="/run/user/$uid" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
            "$@"
    fi
}

start_power_block() {
    run_as_phablet systemd-run --user --quiet --unit=pocox3-router-power-block powerd-cli active >/dev/null 2>&1 || true
}

if ! [ -e "/sys/class/net/$AP_IF" ]; then
    echo "$AP_IF does not exist; enable the NetworkManager hotspot first." >&2
    exit 1
fi

if [ -z "$AP_NET" ]; then
    AP_NET=$(derive_ap_net)
fi
if [ -z "$AP_NET" ]; then
    echo "Cannot derive IPv4 /24 network from $AP_IF; set AP_NET explicitly." >&2
    exit 1
fi
export AP_IF AP_NET

run_as_phablet systemctl --user start xray pocox3-router-ui.service \
    pocox3-status-server.service pocox3-status-updater.timer >/dev/null 2>&1 || true

iptables -N "$INPUT_CHAIN" 2>/dev/null || true
iptables -F "$INPUT_CHAIN"
while iptables -C INPUT -j "$INPUT_CHAIN" 2>/dev/null; do
    iptables -D INPUT -j "$INPUT_CHAIN" || break
done
iptables -I INPUT 1 -j "$INPUT_CHAIN"

iptables -A "$INPUT_CHAIN" -i lo -p tcp -m multiport --dports "$PROXY_PORTS" -j ACCEPT
iptables -A "$INPUT_CHAIN" -i "$AP_IF" -s "$AP_NET" -p tcp -m multiport --dports "$PROXY_PORTS" -j ACCEPT
iptables -A "$INPUT_CHAIN" -i lo -p udp --dport "$UDP_PROXY_PORT" -j ACCEPT
iptables -A "$INPUT_CHAIN" -i "$AP_IF" -s "$AP_NET" -p udp --dport "$UDP_PROXY_PORT" -j ACCEPT
iptables -A "$INPUT_CHAIN" -p tcp -m multiport --dports "$PROXY_PORTS" -j DROP
iptables -A "$INPUT_CHAIN" -p udp --dport "$UDP_PROXY_PORT" -j DROP

"$BASE/start-transparent-tcp.sh"
"$BASE/start-transparent-udp.sh"
start_power_block

echo "POCOX3 NetworkManager router extras enabled on $AP_IF for $AP_NET."
