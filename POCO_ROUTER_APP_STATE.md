# POCO Router app debug state

Date: 2026-05-06.

This file records the current state of the Ubuntu Touch `POCO Router` app experiment, what was tried, what was originally thought not to work, and what should be tried next.

## 2026-05-07 correction

The earlier "eternal loading/splash" results should no longer be treated as proof that those app approaches were broken.

The user later found that Ubuntu Touch/Lomiri was in a generally broken app-launch state during that testing window: built-in apps, including the browser, were also not working correctly. After reboot, the system recovered and the `pxrouter.pocox3` diagnostic app launched far enough to show its yellow background.

Updated conclusion:

- `pxrouter.pocox3` `0.1.1` Qt Widgets yellow-window test is now a known visible baseline after reboot.
- Earlier local `.desktop`, QML, webapp, and click-package attempts are "inconclusive", not confirmed failures.
- Before judging POCO Router app behavior, first verify that built-in apps such as Morph Browser or system settings launch normally.
- If multiple apps are stuck on splash/loading, reboot or recover the Lomiri session before testing POCO Router again.

## 2026-05-07 working result

The proper Ubuntu Touch app path was retried and now works.

Current installed package:

```text
pocorouter.pocox3 0.2.9
app id: pocorouter.pocox3_app_0.2.9
```

Current local source:

```text
D:\projects\pocox3\poco-router-click
```

Current verified screenshot:

```text
D:\projects\pocox3\screenshots\pocorouter-027.png
```

Architecture that worked:

- click package, not plain local `.desktop`;
- native C++ launcher with `QGuiApplication` and `QQuickView`;
- shell launcher with `exec -a "$APP_ID"` so Lomiri gets `sessionName=pocorouter.pocox3_app_0.2.7`;
- QML root is `MainView` from `Lomiri.Components`, with direct child layout;
- root size uses `Screen.width` and `Screen.height`;
- status is fetched from `http://127.0.0.1:8765/status`.

Important lessons:

- `QQmlApplicationEngine` loaded QML but did not create the expected surface for `MainView`; the app stayed at the splash or had no visible content.
- `QQuickView::SizeRootObjectToView` produced a transparent/zero-sized root in this environment.
- `QQuickView::SizeViewToRootObject` plus explicit QML root sizing works.
- `MainView { Page { ... } }` as the first/root layout produced a transparent surface in this test. `MainView { Rectangle { ... } }` works.
- After `adb push` from Windows, executable bits are not reliable. Run `chmod 755 poco-router-launcher` before `click build`.
- `pkcon install-local --allow-untrusted` can hang from ADB. `sudo click install --user=phablet --allow-unauthenticated <click>` installed successfully, even though it printed a user-bus cleanup error.
- Black screenshots can simply mean the display/brightness is off. Force display/brightness before judging app output.

Icon update:

- Canonical icon source is now `D:\projects\pocox3\poco-router-click\poco-router.svg`.
- Derived PNG is `D:\projects\pocox3\poco-router-click\poco-router.png`.
- Regenerate derived PNG with `D:\projects\pocox3\tools\render-poco-router-icon.ps1`.
- `.desktop` now uses `Icon=poco-router.svg`.
- User approved the black/yellow POCO-style icon with dark phone and yellow hotspot waves/circle.
- `lomiri-app-info pocorouter.pocox3_app_0.2.9` reported `Icon Path: /opt/click.ubuntu.com/.click/users/phablet/pocorouter.pocox3/poco-router.svg`.

## Goal

Create a visible Ubuntu Touch/Lomiri app named `POCO Router` with the selected black/yellow icon. The app should eventually manage or display:

- router/hotspot status;
- VPN/Xray status;
- status text from `http://127.0.0.1:8765/status`;
- later, controls for hotspot/VPN/router lists.

The existing web UI on port `8790` should remain untouched for now.

## Known-good parts

- The icon issue is fixed in the newer icon file:
  `D:\projects\pocox3\poco-router-app\poco-router-v2.png`
- Phone-side icon path used by the launcher/click package:
  `/home/phablet/.local/share/poco-router-app/poco-router-v2.png`
  and inside click packages as `poco-router-v2.png`.
- Correct screenshot method is through the system Mir socket:
  `mirscreencast -m /run/mir_socket`, not `/run/user/32011/mir_socket_trusted`.
- Before screenshots, keep the display awake with `powerd-cli display`.
- If the greeter cover is visible while unlocked, hide it with:
  `busctl --user call com.lomiri.LomiriGreeter /com/lomiri/LomiriGreeter com.lomiri.LomiriGreeter HideGreeter`
- A captured screenshot confirmed the v2 icon is no longer shown as an icon inside another icon.

## Local source directories

Legacy/local launcher attempt:

```text
D:\projects\pocox3\poco-router-app
```

Click package attempt:

```text
D:\projects\pocox3\poco-router-click
```

Important screenshots:

```text
D:\projects\pocox3\screenshots\poco-router-click-011-20260506-162601.png
D:\projects\pocox3\screenshots\poco-router-click-012-20260506-163017.png
D:\projects\pocox3\screenshots\poco-router-click-014-20260506-163250.png
D:\projects\pocox3\screenshots\pxrouter-click-010-20260506-163502.png
```

All of these still showed the Lomiri splash/loading screen, not the app content.

## Historical tests originally marked as "did not work"

Important: after the 2026-05-07 correction above, treat the items in this section as historical observations from a bad system state. They are useful clues, but not final evidence that the approaches are invalid.

### 1. Plain local `.desktop` + `qmlscene`

Files were installed under:

```text
/home/phablet/.local/share/poco-router-app
/home/phablet/.local/share/applications/poco-router.desktop
```

`lomiri-app-launch poco-router` started a service, but screenshots showed eternal loading/splash.

Important log symptom:

```text
TaskController::onSessionStarting - sessionName=Main.qml
```

This means `qmlscene` exposed the QML file name as the Mir session name, not the app id expected by Lomiri.

### 2. Plain local native Qt / wrapper attempts

Several local attempts with native binaries and wrappers changed the session name to `poco-router`, but the UI still stayed behind the Lomiri splash/lifecycle screen.

Removing `X-Lomiri-Touch` disabled lifecycle and removed the normal splash behavior, but the app was not properly foregrounded as a phone app.

### 3. Webapp-container wrapper

A wrapper was created:

```text
D:\projects\pocox3\poco-router-app\poco-router-wrapper.sh
```

It launched:

```bash
webapp-container --app-id=poco-router --webappUrlPatterns=http://127.0.0.1:8790/* http://127.0.0.1:8790/
```

Without `exec -a`, the Mir session was:

```text
sessionName=webapp-container
```

With `exec -a poco-router`, the session became:

```text
sessionName=poco-router
```

but it still stayed on the splash/loading screen.

### 4. Click package `pocorouter.pocox3` 0.1.x

Moved to a click package because plain local `.desktop` looked too incomplete for Lomiri lifecycle.

Package id:

```text
pocorouter.pocox3
```

Versions tried:

- `0.1.1`: `Exec=qmlscene SurfaceTest.qml`.
  - Process stayed running.
  - Service active.
  - Log symptom:
    `TaskController::onSessionStarting - sessionName=SurfaceTest.qml`
  - Screenshot still showed splash.

- `0.1.2`: native Qt Quick launcher binary `poco-router`.
  - Process stayed running.
  - Log symptom:
    `TaskController::onSessionStarting - sessionName=poco-router`
  - Screenshot still showed splash.

- `0.1.3`: wrapper with `exec -a "$APP_ID"` initially failed.
  - AppArmor denied `/usr/bin/dirname` from the wrapper:
    `./poco-router-launcher: line 5: /usr/bin/dirname: Permission denied`

- `0.1.4`: wrapper fixed to avoid external `dirname`.
  - Process stayed running.
  - Mir session finally matched the full click app id:
    `TaskController::onSessionStarting - sessionName=pocorouter.pocox3_poco-router_0.1.4`
  - Lomiri logged:
    `WARNING: long App ID encountered`
  - Screenshot still showed splash.

### 5. Short click id `pxrouter.pocox3`

To rule out the long app id warning, a new shorter click package was created:

```text
pxrouter.pocox3
hook: app
```

Version `0.1.0` used the same native Qt Quick launcher with wrapper `exec -a "$APP_ID"`.

Result:

```text
TaskController::onSessionStarting - sessionName=pxrouter.pocox3_app_0.1.0
```

No long app id warning, but screenshot still showed splash.

### 6. Direct run without click lifecycle

Running the binary directly with an invalid `DESKTOP_FILE_HINT` was rejected by Lomiri:

```text
ApplicationManager REJECTED connection from app with pid ... as the app specified by the desktop_file_hint argument could not be found
Mir returned: "Failed to connect: not accepted by server"
```

Running directly with a valid `DESKTOP_FILE_HINT=pxrouter.pocox3_app_0.1.0` kept a process alive, but a screenshot attempt failed with:

```text
Failed to obtain buffer stream from screencast
```

The direct process was killed afterwards.

### 7. Qt Widgets click test

`pxrouter.pocox3` was changed to version `0.1.1` with a simple Qt Widgets full-screen yellow window.

It built and installed:

```text
/home/phablet/.local/share/pxrouter.pocox3_0.1.1_arm64.click
```

It started:

```text
Started: pxrouter.pocox3_app_0.1.1
```

Service status showed:

```text
lomiri-app-launch--application-click--pxrouter.pocox3_app_0.1.1--.service
Main PID: poco-router
argv[0]: pxrouter.pocox3_app_0.1.1
```

Log symptom:

```text
TaskController::onSessionStarting - sessionName=pxrouter.pocox3_app_0.1.1
```

Before a screenshot could be taken, SSH to `<phone-lan-ip>` stopped responding. This means the Widgets test is not yet visually verified.

## Last known connection state

Before losing SSH:

- phone IP used: `<phone-lan-ip>`;
- SSH command used:

```powershell
ssh -i $env:USERPROFILE\.ssh\<private-key-name> -o IdentitiesOnly=yes -o BatchMode=yes phablet@<phone-lan-ip>
```

After the Qt Widgets test launch:

- `ping <phone-lan-ip>` timed out;
- `ssh <phone-lan-ip>` timed out;
- `adb devices -l` showed no devices;
- Windows ARP still had `<phone-lan-ip>` with MAC `<observed-mac-address>`;
- `10.42.0.1` was also not reachable from the PC at that moment.

Do not assume the phone is dead; likely candidates are display/suspend, Wi-Fi address change, hotspot/network switch, or a temporary Lomiri/session problem. Re-check on the phone screen first.

## Current local click source state

At the moment this note was written:

```text
D:\projects\pocox3\poco-router-click
```

is the `pxrouter.pocox3` `0.1.1` Qt Widgets test package, not the final app.

Important files:

```text
manifest.json
poco-router.desktop
poco-router.apparmor
poco-router-launcher
main.cpp
Main.qml
SurfaceTest.qml
poco-router-v2.png
```

`main.cpp` currently builds a very simple Qt Widgets full-screen yellow window with a centered `POCO Router` label. This is intentionally only a diagnostic test.

## Next things to try

1. Verify the system app-launch state first.

Before testing POCO Router, launch a built-in app. If built-in apps also stay on splash/loading, do not draw conclusions about our app yet.

2. Regain connection.

Check whether the phone is awake/unlocked, whether Wi-Fi IP changed, and whether SSH is still running. If SSH returns, immediately check:

```bash
ip -br addr
systemctl --user status --no-pager lomiri-app-launch--application-click--pxrouter.pocox3_app_0.1.1--.service
ps -eo pid,ppid,stat,comm,args | grep -E 'pxrouter|poco-router' | grep -v grep
```

3. If the Widgets test is still running, screenshot it.

Use `/run/mir_socket` and the display inhibitor. The user later confirmed the yellow app content did appear after reboot, so Qt Widgets can break through the splash when the system is healthy.

4. If Widgets also stays on splash while built-in apps work, stop it and inspect Lomiri app launch assumptions.

Stop:

```bash
systemctl --user stop lomiri-app-launch--application-click--pxrouter.pocox3_app_0.1.1--.service
```

Then compare against known working apps, especially `lomiri-system-settings`, `lomiri-calculator-app`, and Morph Browser:

```bash
lomiri-app-info lomiri-system-settings
sed -n '1,160p' /usr/share/applications/lomiri-system-settings.desktop
sed -n '1,160p' /usr/share/applications/morph-browser.desktop
```

5. Try a C++ app using the same app id model as working native apps.

Possible changes to test:

- set both `QCoreApplication::setApplicationName()` and `QGuiApplication::setDesktopFileName()` before app creation;
- set window role/class if Qt exposes it on this platform;
- avoid `QQuickView` and use `QQmlApplicationEngine` plus Lomiri `MainView`;
- try adding `--desktop_file_hint` only if this Qt/Mir stack supports it;
- check whether `APP_ID` should include the version or only `package_hook`.

6. Consider a practical fallback.

If native app integration remains too costly, keep the working web UI and make the launcher open it via the already working Morph Browser or a less isolated local browser wrapper. That would be less elegant, but it gives the user an app icon and usable control surface sooner.

## Cleanup later

Once the next direction is chosen:

- remove the unused `pocorouter.pocox3` click package if not needed;
- remove or archive old local `.desktop` launcher under `/home/phablet/.local/share/applications/poco-router.desktop` if it still exists;
- keep `poco-router-v2.png` as the selected icon;
- document the final package id and install command in `AGENTS.md` and `POCOX3.md`.
