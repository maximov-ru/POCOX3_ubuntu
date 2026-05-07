#!/usr/bin/env python3
import json
import pathlib
import shutil
import time


CONFIG = pathlib.Path("/home/phablet/.config/xray/config.json")


def main() -> None:
    ts = time.strftime("%Y%m%d-%H%M%S")
    backup = CONFIG.with_name(f"{CONFIG.name}.pocox3-before-ap-proxy-{ts}")
    shutil.copy2(CONFIG, backup)

    data = json.loads(CONFIG.read_text())
    inbounds = data.setdefault("inbounds", [])
    inbounds[:] = [
        inbound
        for inbound in inbounds
        if inbound.get("tag") not in ("socks-ap", "http-ap")
    ]

    sniffing = {"enabled": True, "destOverride": ["http", "tls"]}
    inbounds.append(
        {
            "tag": "socks-ap",
            "protocol": "socks",
            "listen": "0.0.0.0",
            "port": 10810,
            "settings": {"auth": "noauth", "udp": True, "ip": "10.42.23.1"},
            "sniffing": sniffing,
        }
    )
    inbounds.append(
        {
            "tag": "http-ap",
            "protocol": "http",
            "listen": "0.0.0.0",
            "port": 10811,
            "settings": {},
            "sniffing": sniffing,
        }
    )

    CONFIG.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")

    print(f"backup={backup}")
    print("inbounds:")
    for inbound in data.get("inbounds", []):
        summary = {
            key: inbound.get(key)
            for key in ("tag", "protocol", "listen", "port")
            if key in inbound
        }
        print(summary)


if __name__ == "__main__":
    main()
