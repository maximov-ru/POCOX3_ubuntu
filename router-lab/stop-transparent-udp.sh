#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./stop-transparent-udp.sh" >&2
    exit 1
fi

AP_IF=${AP_IF:-ap0}
AP_NET=${AP_NET:-10.42.23.0/24}
XRAY_PORT=${XRAY_PORT:-12346}
MARK=${MARK:-0x1}
TABLE=${TABLE:-100}
CHAIN=POCOX3_TPROXY_UDP

while :; do
    rule=$(iptables -t mangle -S PREROUTING 2>/dev/null | awk -v chain="$CHAIN" '$0 ~ ("-j " chain) { sub(/^-A PREROUTING/, "-D PREROUTING"); print; exit }')
    [ -n "$rule" ] || break
    iptables -t mangle $rule || break
done
iptables -t mangle -F "$CHAIN" 2>/dev/null || true
iptables -t mangle -X "$CHAIN" 2>/dev/null || true

while iptables -C POCOX3_INPUT -i "$AP_IF" -s "$AP_NET" -p udp --dport "$XRAY_PORT" -j ACCEPT 2>/dev/null; do
    iptables -D POCOX3_INPUT -i "$AP_IF" -s "$AP_NET" -p udp --dport "$XRAY_PORT" -j ACCEPT || break
done
while iptables -C POCOX3_INPUT -p udp --dport "$XRAY_PORT" -j DROP 2>/dev/null; do
    iptables -D POCOX3_INPUT -p udp --dport "$XRAY_PORT" -j DROP || break
done

while ip rule del fwmark "$MARK"/"$MARK" table "$TABLE" 2>/dev/null; do :; done
ip route flush table "$TABLE" 2>/dev/null || true

echo "Transparent UDP proxy disabled."
