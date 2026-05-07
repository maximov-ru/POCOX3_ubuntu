#!/bin/sh
set -eu

CHAIN=POCOX3_TPROXY_TCP

echo "--- xray transparent port"
ss -lntup 2>/dev/null | awk '$5 ~ /:12345$/ {print}' || true

echo "--- nat rules"
iptables -t nat -S PREROUTING 2>/dev/null | grep "$CHAIN" || true
iptables -t nat -S "$CHAIN" 2>/dev/null || true

echo "--- nat counters"
iptables -t nat -v -x -L "$CHAIN" -n 2>/dev/null || true

echo "--- recent xray log"
journalctl --user -u xray --no-pager -n 20 2>/dev/null || true
