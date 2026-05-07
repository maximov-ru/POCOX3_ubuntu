#!/bin/sh
set -eu

BASE=/home/phablet/.local/share/pocox3-router
XRAY=/home/phablet/.local/opt/xray/xray
CONFIG=/home/phablet/.config/xray/config.json

"$BASE/apply-routing-rules.py"
"$XRAY" run -test -config "$CONFIG"
systemctl --user restart xray
sleep 1
systemctl --user is-active xray
ss -lntup 2>/dev/null | awk '$5 ~ /:(10808|10809|10810|10811|12345)$/ {print}' || true
