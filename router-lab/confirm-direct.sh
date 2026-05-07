#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root, for example: sudo ./confirm-direct.sh" >&2
    exit 1
fi

RUN=/run/pocox3-router
mkdir -p "$RUN"
touch "$RUN/confirmed"
systemctl stop pocox3-router-rollback.timer pocox3-router-rollback.service >/dev/null 2>&1 || true
echo "POCOX3 direct hotspot confirmed; rollback cancelled."
