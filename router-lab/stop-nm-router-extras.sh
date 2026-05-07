#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./stop-nm-router-extras.sh" >&2
    exit 1
fi

BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
INPUT_CHAIN=POCOX3_INPUT

run_as_phablet() {
    uid=$(id -u phablet 2>/dev/null || true)
    if [ -n "$uid" ] && [ -S "/run/user/$uid/bus" ]; then
        sudo -u phablet env \
            XDG_RUNTIME_DIR="/run/user/$uid" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
            "$@"
    fi
}

"$BASE/stop-transparent-udp.sh" >/dev/null 2>&1 || true
"$BASE/stop-transparent-tcp.sh" >/dev/null 2>&1 || true

while iptables -C INPUT -j "$INPUT_CHAIN" 2>/dev/null; do
    iptables -D INPUT -j "$INPUT_CHAIN" || break
done
iptables -F "$INPUT_CHAIN" 2>/dev/null || true
iptables -X "$INPUT_CHAIN" 2>/dev/null || true

run_as_phablet systemctl --user stop pocox3-router-power-block.service >/dev/null 2>&1 || true

echo "POCOX3 NetworkManager router extras disabled."
