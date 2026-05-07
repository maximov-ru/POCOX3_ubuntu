#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./stop-transparent-tcp.sh" >&2
    exit 1
fi

AP_IF=${AP_IF:-ap0}
AP_NET=${AP_NET:-10.42.23.0/24}
CHAIN=POCOX3_TPROXY_TCP

while :; do
    rule=$(iptables -t nat -S PREROUTING 2>/dev/null | awk -v chain="$CHAIN" '$0 ~ ("-j " chain) { sub(/^-A PREROUTING/, "-D PREROUTING"); print; exit }')
    [ -n "$rule" ] || break
    iptables -t nat $rule || break
done
iptables -t nat -F "$CHAIN" 2>/dev/null || true
iptables -t nat -X "$CHAIN" 2>/dev/null || true

echo "Transparent TCP proxy disabled."
