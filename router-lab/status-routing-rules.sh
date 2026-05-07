#!/bin/sh
set -eu

python3 - <<'PY'
import json
import pathlib

config = pathlib.Path("/home/phablet/.config/xray/config.json")
data = json.loads(config.read_text())
print("--- outbounds")
for outbound in data.get("outbounds", []):
    print({k: outbound.get(k) for k in ("tag", "protocol") if k in outbound})
print("--- routing")
routing = data.get("routing") or {}
print("domainStrategy:", routing.get("domainStrategy"))
for rule in routing.get("rules", []):
    summary = {
        k: rule.get(k)
        for k in ("ruleTag", "outboundTag", "domain", "ip", "network")
        if k in rule
    }
    print(summary)
PY

echo "--- rule files"
for f in default-policy.txt direct-domains.txt vpn-domains.txt direct-ips.txt vpn-ips.txt; do
    echo "### $f"
    sed -n '1,80p' "/home/phablet/.local/share/pocox3-router/rules/$f" 2>/dev/null || true
done
