#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./start-transparent-tcp.sh" >&2
    exit 1
fi

AP_IF=${AP_IF:-ap0}
AP_NET=${AP_NET:-10.42.23.0/24}
XRAY_PORT=${XRAY_PORT:-12345}
CHAIN=POCOX3_TPROXY_TCP

iptables -t nat -N "$CHAIN" 2>/dev/null || true
iptables -t nat -F "$CHAIN"

# Keep local/router traffic reachable and avoid redirect loops for private LANs.
iptables -t nat -A "$CHAIN" -d 0.0.0.0/8 -j RETURN
iptables -t nat -A "$CHAIN" -d 10.0.0.0/8 -j RETURN
iptables -t nat -A "$CHAIN" -d 127.0.0.0/8 -j RETURN
iptables -t nat -A "$CHAIN" -d 169.254.0.0/16 -j RETURN
iptables -t nat -A "$CHAIN" -d 172.16.0.0/12 -j RETURN
iptables -t nat -A "$CHAIN" -d 192.168.0.0/16 -j RETURN
iptables -t nat -A "$CHAIN" -d 224.0.0.0/4 -j RETURN
iptables -t nat -A "$CHAIN" -d 240.0.0.0/4 -j RETURN
iptables -t nat -A "$CHAIN" -p tcp -j REDIRECT --to-ports "$XRAY_PORT"

iptables -t nat -C PREROUTING -i "$AP_IF" -s "$AP_NET" -p tcp -j "$CHAIN" 2>/dev/null || \
    iptables -t nat -I PREROUTING 1 -i "$AP_IF" -s "$AP_NET" -p tcp -j "$CHAIN"

echo "Transparent TCP proxy enabled for $AP_NET on $AP_IF -> Xray port $XRAY_PORT."
echo "This redirects TCP only. DNS/UDP/QUIC are not handled by this step."
