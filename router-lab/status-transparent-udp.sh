#!/bin/sh
set -eu

CHAIN=POCOX3_TPROXY_UDP

echo "--- xray udp transparent port"
ss -lnup 2>/dev/null | awk '$5 ~ /:12346$/ {print}' || true

echo "--- policy routing"
ip rule show | grep 'fwmark 0x1' || true
ip route show table 100 2>/dev/null || true

echo "--- mangle rules"
iptables -t mangle -S PREROUTING 2>/dev/null | grep "$CHAIN" || true
iptables -t mangle -S "$CHAIN" 2>/dev/null || true

echo "--- mangle counters"
iptables -t mangle -v -x -L "$CHAIN" -n 2>/dev/null || true

echo "--- input protection"
iptables -v -x -L POCOX3_INPUT -n 2>/dev/null | sed -n '1,80p' || true
