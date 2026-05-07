#!/usr/bin/env python3
import json
import pathlib
import shutil
import time


CONFIG = pathlib.Path("/home/phablet/.config/xray/config.json")


def main() -> None:
    ts = time.strftime("%Y%m%d-%H%M%S")
    backup = CONFIG.with_name(f"{CONFIG.name}.pocox3-before-transparent-tcp-{ts}")
    shutil.copy2(CONFIG, backup)

    data = json.loads(CONFIG.read_text())
    inbounds = data.setdefault("inbounds", [])
    inbounds[:] = [
        inbound
        for inbound in inbounds
        if inbound.get("tag") != "transparent-tcp-ap"
    ]

    inbounds.append(
        {
            "tag": "transparent-tcp-ap",
            "protocol": "dokodemo-door",
            "listen": "0.0.0.0",
            "port": 12345,
            "settings": {
                "network": "tcp",
                "followRedirect": True,
            },
            "sniffing": {
                "enabled": True,
                "destOverride": ["http", "tls"],
            },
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
