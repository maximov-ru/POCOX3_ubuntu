# Lomiri UI Notes

## Greeter Background

Custom lockscreen background installed:

```text
/home/phablet/Pictures/pocox3-lockscreen.png
```

Greeter setting:

```bash
gsettings set com.lomiri.Shell.Greeter background-picture-uri 'file:///home/phablet/Pictures/pocox3-lockscreen.png'
```

Original background was:

```text
file:///usr/share/backgrounds/lomiri-default-background.png
```

## Greeter Clock / Status Text

Main file:

```text
/usr/share/lomiri/Greeter/Clock.qml
```

Changes:

- smaller clock;
- slightly changed spacing;
- status label under the date;
- status fetched from local HTTP endpoint:

```text
http://127.0.0.1:8765/status
```

Provider is the C status server. See `UBUNTU_TOUCH_CORE.md`.

## Top Panel / Camera Safe Area

Main panel file:

```text
/usr/share/lomiri/Panel/Panel.qml
```

Indicator item file:

```text
/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml
```

Known-good debug state:

- red camera circle overlay was tuned to match the camera cutout;
- active diameter became `units.dp(25)`;
- center Y became `units.dp(22.5)`;
- empty-icon spacer approach was used, not transform-based shifting.

Failed safe-area approaches:

- limiting indicator overflow width hid icons;
- delegate `transform: Translate` moved too much, including clock;
- broad spacer/content offset created a large right-side offset.

Do not reapply those failed approaches without a fresh plan.

Known keyboard issue:

- Missing PIN keyboard was likely caused by repeated greeter restarts/screencast experiments causing `maliit-server` to lose the Mir socket and hit systemd rate limiting.
- Recovery used: reset failed units and restart `maliit-server` after `lomiri-full-greeter.service` is active.

## Screenshot Recipe

Correct Mir socket:

```text
/run/mir_socket
```

Do not use:

```text
/run/user/32011/mir_socket_trusted
```

Basic remote flow:

```bash
systemd-run --user --quiet --unit=poco-screenshot-display -p RuntimeMaxSec=30 powerd-cli display >/dev/null 2>&1 || true
sleep 1
busctl --user call com.lomiri.LomiriGreeter /com/lomiri/LomiriGreeter com.lomiri.LomiriGreeter HideGreeter >/dev/null 2>&1 || true
sleep 1
mirscreencast -m /run/mir_socket -n 1 -f /tmp/poco-shot.rgba
```

Raw capture format on this device:

```text
1080x2400 RGBA
```

Convert RGBA to BGRA before saving as PNG through Windows `System.Drawing`.

The full PowerShell conversion recipe is preserved in the archived old `AGENTS.md`.
