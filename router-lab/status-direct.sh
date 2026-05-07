#!/bin/sh
set -eu

RUN=/run/pocox3-router
LOG=/var/log/pocox3-router
AP_IF=${AP_IF:-ap0}
FWD_CHAIN=POCOX3_FWD
NAT_CHAIN=POCOX3_NAT
INPUT_CHAIN=POCOX3_INPUT

echo "--- interfaces"
ip -br addr show "$AP_IF" 2>/dev/null || true
ip -br addr show wlan0 2>/dev/null || true

echo "--- processes"
for name in hostapd dnsmasq; do
    pidfile="$RUN/$name.pid"
    if [ -f "$pidfile" ]; then
        pid=$(cat "$pidfile" 2>/dev/null || true)
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            echo "$name: running pid=$pid"
        else
            echo "$name: pidfile exists but process is not running"
        fi
    else
        echo "$name: no pidfile"
    fi
done

echo "--- forwarding"
sysctl net.ipv4.ip_forward 2>/dev/null || true

echo "--- power block"
systemctl --user is-active pocox3-router-power-block.service 2>/dev/null || true
repowerd-cli listsysrequests 2>/dev/null || true

echo "--- iptables"
iptables -S "$FWD_CHAIN" 2>/dev/null || true
iptables -S "$INPUT_CHAIN" 2>/dev/null || true
iptables -t nat -S "$NAT_CHAIN" 2>/dev/null || true

echo "--- dhcp leases"
cat "$RUN/dnsmasq.leases" 2>/dev/null || true

echo "--- hostapd stations"
hostapd_cli -i "$AP_IF" all_sta 2>/dev/null || true

echo "--- recent hostapd log"
tail -n 20 "$LOG/hostapd.log" 2>/dev/null || true

echo "--- recent dnsmasq log"
tail -n 20 "$LOG/dnsmasq.log" 2>/dev/null || true
