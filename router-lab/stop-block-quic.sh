#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./stop-block-quic.sh" >&2
    exit 1
fi

AP_IF=${AP_IF:-ap0}
CHAIN=${CHAIN:-POCOX3_FWD}

while iptables -C "$CHAIN" -i "$AP_IF" -p udp --dport 443 -j REJECT 2>/dev/null; do
    iptables -D "$CHAIN" -i "$AP_IF" -p udp --dport 443 -j REJECT || break
done

echo "UDP/443 block removed."
