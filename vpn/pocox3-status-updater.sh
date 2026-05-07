#!/bin/sh
set -eu

out="$HOME/status_text"
cache_dir="$HOME/.cache/pocox3-status"
ram_cache="$cache_dir/ram"
disk_cache="$cache_dir/disk"
now="$(date +%s)"

mkdir -p "$cache_dir"

cache_is_fresh() {
    file="$1"
    ttl="$2"
    [ -f "$file" ] || return 1
    stamp="$(sed -n '1p' "$file" 2>/dev/null || true)"
    case "$stamp" in
        *[!0-9]*|"") return 1 ;;
    esac
    [ $((now - stamp)) -lt "$ttl" ]
}

read_cache_value() {
    sed -n '2p' "$1" 2>/dev/null || true
}

write_cache_value() {
    file="$1"
    value="$2"
    {
        printf '%s\n' "$now"
        printf '%s\n' "$value"
    } > "$file"
}

ip_addr="$(ip -o -4 addr show wlan0 2>/dev/null | awk '{split($4, a, "/"); print a[1]; exit}')"
[ -n "$ip_addr" ] || ip_addr="no-wifi"

ssh_state="$(systemctl is-active ssh 2>/dev/null || true)"
[ "$ssh_state" = "active" ] && ssh_state="on" || ssh_state="off"

vpn_state="$(systemctl --user is-active xray 2>/dev/null || true)"
[ "$vpn_state" = "active" ] && vpn_state="on" || vpn_state="off"

battery="$(upower -i /org/freedesktop/UPower/devices/DisplayDevice 2>/dev/null | awk '/percentage:/ {print $2; exit}')"
[ -n "$battery" ] || battery="n/a"

if cache_is_fresh "$ram_cache" 15; then
    ram_free="$(read_cache_value "$ram_cache")"
else
    ram_free="$(LC_ALL=C awk '/MemAvailable:/ {printf "%.2f GB", $2 / 1024 / 1024; found=1} END {if (!found) print "n/a"}' /proc/meminfo)"
    write_cache_value "$ram_cache" "$ram_free"
fi

if cache_is_fresh "$disk_cache" 600; then
    disk_free="$(read_cache_value "$disk_cache")"
else
    disk_free="$(df -BG /home 2>/dev/null | LC_ALL=C awk 'NR==2 {gsub(/G/, "", $4); printf "%.2f GB", $4 + 0; found=1} END {if (!found) print "n/a"}')"
    write_cache_value "$disk_cache" "$disk_free"
fi

{
    printf 'IP %s | SSH %s | Bat %s | VPN %s\n' "$ip_addr" "$ssh_state" "$battery" "$vpn_state"
    printf 'RAM %s free | Disk %s free\n' "$ram_free" "$disk_free"
} > "$out"
