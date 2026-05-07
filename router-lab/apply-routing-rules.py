#!/usr/bin/env python3
import ipaddress
import json
import pathlib
import shutil
import sys
import time


BASE = pathlib.Path("/home/phablet/.local/share/pocox3-router")
RULES = BASE / "rules"
CONFIG = pathlib.Path("/home/phablet/.config/xray/config.json")
MANAGED_PREFIX = "pocox3-"


def load_lines(path: pathlib.Path) -> list[str]:
    if not path.exists():
        return []
    lines: list[str] = []
    for raw in path.read_text().splitlines():
        line = raw.split("#", 1)[0].strip()
        if line:
            lines.append(line)
    return lines


def normalize_domain(line: str) -> str:
    known_prefixes = ("domain:", "full:", "keyword:", "regexp:", "geosite:", "ext:")
    if line.startswith(known_prefixes):
        return line
    if line.startswith("*."):
        return f"domain:{line[2:]}"
    return f"domain:{line}"


def normalize_ip(line: str) -> str:
    if line.startswith(("geoip:", "ext:")):
        return line
    negated = line.startswith("!")
    value = line[1:] if negated else line
    ipaddress.ip_network(value, strict=False)
    return line


def load_domains(name: str) -> list[str]:
    return [normalize_domain(line) for line in load_lines(RULES / name)]


def load_ips(name: str) -> list[str]:
    result: list[str] = []
    errors: list[str] = []
    for line in load_lines(RULES / name):
        try:
            result.append(normalize_ip(line))
        except ValueError as exc:
            errors.append(f"{name}: invalid IP/CIDR rule {line!r}: {exc}")
    if errors:
        raise SystemExit("\n".join(errors))
    return result


def outbound_tag(data: dict, protocol: str, fallback: str) -> str:
    for outbound in data.get("outbounds", []):
        if outbound.get("protocol") == protocol:
            tag = outbound.get("tag")
            if tag:
                return tag
    return fallback


def ensure_direct_outbound(data: dict) -> str:
    outbounds = data.setdefault("outbounds", [])
    for outbound in outbounds:
        if outbound.get("tag") == "direct":
            outbound["protocol"] = "freedom"
            outbound.setdefault("settings", {})
            return "direct"
    outbounds.append({"tag": "direct", "protocol": "freedom", "settings": {}})
    return "direct"


def make_rule(rule_tag: str, outbound: str, **fields: object) -> dict:
    rule = {"type": "field", "outboundTag": outbound, "ruleTag": rule_tag}
    rule.update(fields)
    return rule


def main() -> None:
    if not CONFIG.exists():
        raise SystemExit(f"Missing Xray config: {CONFIG}")

    data = json.loads(CONFIG.read_text())
    direct_tag = ensure_direct_outbound(data)
    vpn_tag = outbound_tag(data, "vless", "vless-reality-out")

    default_policy = (RULES / "default-policy.txt").read_text().strip().lower()
    if default_policy not in {"vpn", "direct"}:
        raise SystemExit("rules/default-policy.txt must contain either 'vpn' or 'direct'")
    default_tag = vpn_tag if default_policy == "vpn" else direct_tag

    direct_domains = load_domains("direct-domains.txt")
    vpn_domains = load_domains("vpn-domains.txt")
    direct_ips = load_ips("direct-ips.txt")
    vpn_ips = load_ips("vpn-ips.txt")

    routing = data.setdefault("routing", {})
    routing["domainStrategy"] = "IPIfNonMatch"
    old_rules = routing.get("rules", [])
    unmanaged = [
        rule
        for rule in old_rules
        if not str(rule.get("ruleTag", "")).startswith(MANAGED_PREFIX)
    ]

    managed: list[dict] = [
        make_rule("pocox3-private-direct", direct_tag, ip=["geoip:private"]),
    ]
    if direct_domains:
        managed.append(
            make_rule(
                "pocox3-direct-domains",
                direct_tag,
                domain=direct_domains,
            )
        )
    if direct_ips:
        managed.append(make_rule("pocox3-direct-ips", direct_tag, ip=direct_ips))
    if vpn_domains:
        managed.append(make_rule("pocox3-vpn-domains", vpn_tag, domain=vpn_domains))
    if vpn_ips:
        managed.append(make_rule("pocox3-vpn-ips", vpn_tag, ip=vpn_ips))
    managed.extend(unmanaged)
    managed.append(
        make_rule(
            f"pocox3-default-{default_policy}",
            default_tag,
            network="tcp,udp",
        )
    )
    routing["rules"] = managed

    ts = time.strftime("%Y%m%d-%H%M%S")
    backup = CONFIG.with_name(f"{CONFIG.name}.pocox3-before-routing-rules-{ts}")
    shutil.copy2(CONFIG, backup)
    CONFIG.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")

    print(f"backup={backup}")
    print(f"default={default_policy} tag={default_tag}")
    print(f"vpn_tag={vpn_tag} direct_tag={direct_tag}")
    print(f"direct_domains={len(direct_domains)} direct_ips={len(direct_ips)}")
    print(f"vpn_domains={len(vpn_domains)} vpn_ips={len(vpn_ips)}")
    print("managed_rules:")
    for rule in managed:
        tag = rule.get("ruleTag", "<unmanaged>")
        outbound = rule.get("outboundTag", "?")
        keys = ",".join(k for k in ("domain", "ip", "network") if k in rule)
        print(f"- {tag} -> {outbound} ({keys})")


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print(f"error: {exc}", file=sys.stderr)
        raise
