# POCO Router App

User chose app name:

```text
POCO Router
```

Icon direction chosen: variant 4 from generated ideas.

## 2026-05-07 Reclassification

The user later discovered that the endless-loading behavior happened while Ubuntu Touch/Lomiri was in a generally broken app-launch state: built-in apps such as the browser also did not work correctly at that time.

After reboot, the system recovered and the diagnostic `pxrouter.pocox3` app did show its yellow background. Therefore many previous "did not work" app experiments are now considered inconclusive rather than genuinely failed.

Old fallback baseline:

```text
pxrouter.pocox3 0.1.1
Qt Widgets
yellow full-screen diagnostic window visible after reboot
```

When testing app changes, always compare with at least one built-in app first. If Morph Browser or system settings are also stuck on splash/loading, reboot or recover the Lomiri session before judging our app.

## Working Native App Baseline

Date: 2026-05-07.

Technically correct direction chosen:

- package as a `click` package;
- use a native Qt Quick/QML UI with `Lomiri.Components`;
- use a tiny C++ launcher built with `qmake`/Qt Quick, not Qt Widgets for the real app;
- keep the web UI on port `8790` separate for now.

Current working app:

```text
pocorouter.pocox3 0.2.9
Lomiri app id: pocorouter.pocox3_app_0.2.9
Local source: D:\projects\pocox3\poco-router-click
Phone package: /home/phablet/build/poco-router-click/pocorouter.pocox3_0.2.9_arm64.click
Installed under: /opt/click.ubuntu.com/pocorouter.pocox3/0.2.9
Screenshot: D:\projects\pocox3\screenshots\pocorouter-027.png
```

It displays:

- app title `POCO Router`;
- contents fetched from `http://127.0.0.1:8765/status`;
- refresh button.

Important implementation details:

- `main.cpp` uses `QGuiApplication + QQuickView`, not `QQmlApplicationEngine`. `MainView` is an item-style root and needs a `QQuickView` wrapper to create a Mir surface.
- `poco-router-launcher` uses `exec -a "$APP_ID"` so Lomiri sees the full click app id as `sessionName`.
- After pushing from Windows, run `chmod 755 poco-router-launcher` before `click build`; otherwise `aa-exec` fails with `Permission denied`.
- `QQuickView::SizeViewToRootObject` works with QML root sizing from `Screen.width` / `Screen.height`.
- A `MainView` with a direct `Rectangle` child renders correctly. A direct `Page { ... }` child under `MainView` produced a transparent surface in this experiment.
- `click install --user=phablet --allow-unauthenticated` run under `sudo` prints a D-Bus/user-bus error during cleanup, but the package still installs and `click list` shows the new version.

Known harmless/current warnings:

- `library "eglSubDriverAndroid.so" not found`;
- AppArmor denies direct NetworkManager D-Bus calls triggered by Lomiri connectivity internals;
- `QObject::startTimer: Timers cannot be started from another thread`.

These warnings did not prevent the UI from rendering or reading the local HTTP status endpoint.

Approved icon baseline:

- SVG source: `D:\projects\pocox3\poco-router-click\poco-router.svg`.
- Derived PNG: `D:\projects\pocox3\poco-router-click\poco-router.png`.
- Render script: `D:\projects\pocox3\tools\render-poco-router-icon.ps1`.
- Design approved by the user: black/yellow POCO-style background, dark phone, yellow hotspot waves/circle.
- Desktop file uses `Icon=poco-router.svg`; `lomiri-app-info pocorouter.pocox3_app_0.2.9` reports the SVG path.
- Old `poco-router-v2.png` was removed from the click package source to avoid carrying the previous nested-icon look.
- Legacy `poco-router-app` icon files were also synced to the approved SVG/PNG so the old folder does not keep the rejected design.

Screenshot note:

- For app screenshots, first force brightness/display on. Otherwise `mirscreencast` can return an all-black frame even when the app is running.
- Working commands included `setUserBrightness 255`, `keepDisplayOn`, optional Greeter `HideGreeter`, then `mirscreencast -m /run/mir_socket`.

## Legacy QML Attempt

Files on PC:

```text
D:\projects\pocox3\poco-router-app\Main.qml
D:\projects\pocox3\poco-router-app\poco-router.desktop
D:\projects\pocox3\poco-router-app\poco-router.png
```

Files on phone:

```text
/home/phablet/.local/share/poco-router-app/Main.qml
/home/phablet/.local/share/poco-router-app/poco-router.png
/home/phablet/.local/share/applications/poco-router.desktop
```

It appeared as app id `poco-router`, but UI/debugging was not fully finished.

## Click Package Debugging

Long debugging state was saved separately:

```text
D:\projects\pocox3\POCO_ROUTER_APP_STATE.md
```

Most recent local source:

```text
D:\projects\pocox3\poco-router-click
```

Last diagnostic click package:

```text
pxrouter.pocox3 0.1.1
```

It was a simple Qt Widgets full-screen yellow window. It was installed/launched, but verification was interrupted when network access to the phone failed before screenshot confirmation.

Update: the user later confirmed this app did launch visibly after reboot and showed the yellow background.

## Next Checks

After access is stable, do not assume earlier splash/loading screenshots mean the implementation was bad. First verify that the system app-launch state is healthy:

```bash
lomiri-app-launch morph-browser
lomiri-app-launch lomiri-system-settings
```

Then check the diagnostic app:

```bash
systemctl --user status 'lomiri-app-launch--application-click--pxrouter.pocox3_app_0.1.1--.service'
systemctl --user stop 'lomiri-app-launch--application-click--pxrouter.pocox3_app_0.1.1--.service'
```

Then capture a screenshot using the recipe in `LOMIRI_UI.md`.

## UI Direction

Keep the app simple first:

- status overview;
- hotspot toggle through Lomiri/NetworkManager;
- VPN/routing status;
- link or embedded controls for route lists later.

The web UI on port `8790` exists and should not be mixed into the app until the app shell is reliable.
