#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./start-block-quic.sh" >&2
    exit 1
fi

AP_IF=${AP_IF:-ap0}
CHAIN=${CHAIN:-POCOX3_FWD}

iptables -C "$CHAIN" -i "$AP_IF" -p udp --dport 443 -j REJECT 2>/dev/null || \
    iptables -I "$CHAIN" 1 -i "$AP_IF" -p udp --dport 443 -j REJECT

echo "UDP/443 blocked for $AP_IF clients to force TCP fallback."
