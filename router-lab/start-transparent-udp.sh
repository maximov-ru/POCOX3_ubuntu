#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./start-transparent-udp.sh" >&2
    exit 1
fi

AP_IF=${AP_IF:-ap0}
AP_NET=${AP_NET:-10.42.23.0/24}
XRAY_PORT=${XRAY_PORT:-12346}
MARK=${MARK:-0x1}
TABLE=${TABLE:-100}
CHAIN=POCOX3_TPROXY_UDP

while ip rule del fwmark "$MARK"/"$MARK" table "$TABLE" 2>/dev/null; do :; done
ip rule add fwmark "$MARK"/"$MARK" table "$TABLE"
ip route replace local 0.0.0.0/0 dev lo table "$TABLE"

iptables -t mangle -N "$CHAIN" 2>/dev/null || true
iptables -t mangle -F "$CHAIN"

# Keep local/router traffic reachable and avoid proxying broadcast/multicast.
iptables -t mangle -A "$CHAIN" -d 0.0.0.0/8 -j RETURN
iptables -t mangle -A "$CHAIN" -d 10.0.0.0/8 -j RETURN
iptables -t mangle -A "$CHAIN" -d 127.0.0.0/8 -j RETURN
iptables -t mangle -A "$CHAIN" -d 169.254.0.0/16 -j RETURN
iptables -t mangle -A "$CHAIN" -d 172.16.0.0/12 -j RETURN
iptables -t mangle -A "$CHAIN" -d 192.168.0.0/16 -j RETURN
iptables -t mangle -A "$CHAIN" -d 224.0.0.0/4 -j RETURN
iptables -t mangle -A "$CHAIN" -d 240.0.0.0/4 -j RETURN
iptables -t mangle -A "$CHAIN" -p udp -j TPROXY --on-port "$XRAY_PORT" --tproxy-mark "$MARK"/"$MARK"

iptables -t mangle -C PREROUTING -i "$AP_IF" -s "$AP_NET" -p udp -j "$CHAIN" 2>/dev/null || \
    iptables -t mangle -I PREROUTING 1 -i "$AP_IF" -s "$AP_NET" -p udp -j "$CHAIN"

iptables -C POCOX3_INPUT -i "$AP_IF" -s "$AP_NET" -p udp --dport "$XRAY_PORT" -j ACCEPT 2>/dev/null || \
    iptables -I POCOX3_INPUT 1 -i "$AP_IF" -s "$AP_NET" -p udp --dport "$XRAY_PORT" -j ACCEPT
iptables -C POCOX3_INPUT -p udp --dport "$XRAY_PORT" -j DROP 2>/dev/null || \
    iptables -A POCOX3_INPUT -p udp --dport "$XRAY_PORT" -j DROP

echo "Transparent UDP proxy enabled for $AP_NET on $AP_IF -> Xray port $XRAY_PORT."
echo "DNS to the router itself is excluded; dnsmasq upstream queries are still direct unless handled separately."
