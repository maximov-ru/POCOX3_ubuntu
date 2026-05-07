/# POCO X3 NFC: заметки и план бэкапа

Дата последней проверки: 2026-05-05.

## Цель

Сделать из POCO X3 NFC маленький Linux-сервер, но перед экспериментами сохранить возможность вернуться назад и отдельно сохранить уникальные разделы телефона.

Загрузчик уже разблокирован, по твоим словам. Это хорошо: бэкап и установка альтернативных систем становятся реалистичными.

## Что мы уже выяснили

Телефон POCO X3 NFC обычно имеет кодовое имя `surya`.

Вариант POCO X3 для Индии часто связан с `karna`, поэтому перед прошивками важно точно проверить модель и регион.

Подходящие ОС по смыслу:

- `postmarketOS`: лучший вариант для настоящего Linux-сервера.
- `LineageOS + Termux`: самый практичный и стабильный вариант для "сервер на телефоне".
- `Ubuntu Touch`: хороший Linux-телефон, но не самый удобный headless-сервер.
- `/e/OS`, PixelOS, crDroid, Halcyon: Android-прошивки, сервер возможен через Termux, но это не полноценный Linux-дистрибутив.

## Что я проверил на компьютере

В системе есть:

```text
adb      C:\Program Files\platform-tools\adb.exe
fastboot C:\Program Files\platform-tools\fastboot.exe
```

Я выполнил:

```powershell
adb devices -l
fastboot devices -l
adb start-server; adb devices -l
```

Первый результат: телефон пока не был виден ни через `adb`, ни через `fastboot`.

Позже телефон появился через `adb`:

```text
<device-serial> device product:surya_global model:M2007J20CG device:surya
```

Потом я перевёл его в fastboot и обратно. В fastboot он тоже виден:

```text
<device-serial> fastboot
```

Windows показывает его как `Android Bootloader Interface`.

## Что уже сохранено

Папка текущего бэкапа:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400
```

Там сохранены:

```text
getprop.txt
partitions-by-name.txt
fastboot-getvar-all.txt
fastboot-oem-device-info.txt
uname-a.txt
proc-version.txt
mount.txt
df-h.txt
dumpsys-battery.txt
critical-block-permissions.txt
stock-rom-links.txt
MANIFEST.txt
```

`MANIFEST.txt` содержит SHA256-хэши сохранённых файлов.

## Какое recovery сработало

Мы скачали и временно загрузили TWRP:

```text
D:\projects\pocox3\recoveries\twrp-3.7.1_12-1-surya-19.06.img
```

Источник:

```text
https://sourceforge.net/projects/surya-aosp/files/Recovery/twrp-3.7.1_12-1-surya-19.06.img/download
```

Проверка файла:

```text
Размер: 134217728 bytes
SHA256: 978C70A7317BC55A204FDA48130C4BF5A958BEA36F83211416F9FA1FFBF31ABE
```

Команда была временная, без постоянной прошивки recovery:

```powershell
fastboot boot .\recoveries\twrp-3.7.1_12-1-surya-19.06.img
```

Recovery загрузилось успешно:

```text
adb devices -> recovery product:surya model:POCO_X3 device:surya
adb shell id -> uid=0(root)
```

То есть TWRP подходит для нашей задачи.

## Дампы разделов уже сняты

Критичные уникальные разделы сохранены здесь:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400\critical-partitions
```

Файлы:

```text
persist.img    33554432 bytes
modemst1.img    2097152 bytes
modemst2.img    2097152 bytes
fsg.img        10485760 bytes
fsc.img          131072 bytes
bluetooth.img   1048576 bytes
```

Дополнительные полезные разделы сохранены здесь:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400\extra-partitions
```

Файлы:

```text
boot.img          134217728 bytes
recovery.img      134217728 bytes
dtbo.img           25165824 bytes
vbmeta.img            65536 bytes
vbmeta_system.img     65536 bytes
modem.img         268435456 bytes
```

Контрольные суммы лежат в:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400\MANIFEST.txt
```

Отдельный список размеров:

```text
D:\projects\pocox3\backups\poco-x3-20260505-000400\partition-image-sizes.txt
```

Важная деталь: первая попытка через `dd` дала файлы на 79-80 байт больше из-за служебного вывода `dd` в поток. Я это заметил и переснял всё через `cat /dev/block/...`, после чего размеры стали точно совпадать с размерами разделов.

## Точные данные телефона

```text
Модель: M2007J20CG
Кодовое имя: surya
Продукт: surya_global
Android: 12
MIUI: V14.0.2.0.SJGMIXM
MIUI version name: V140
Fingerprint: POCO/surya_global/surya:12/SKQ1.211019.001/V14.0.2.0.SJGMIXM:user/release-keys
Kernel: 4.14.190-perf-gc58615f0c505
HW version: 4.30.0
```

Загрузчик:

```text
ro.boot.flash.locked: 0
ro.boot.verifiedbootstate: orange
fastboot unlocked: yes
Device unlocked: true
Device critical unlocked: true
anti: 2
variant: SM7 UFS
```

Память:

```text
/data: 105G всего, 13G занято, 91G свободно
```

На момент проверки батарея была 87%, температура около 32.3 C.

## Что сделать на телефоне, чтобы продолжить

Если телефон загружен в Android и вдруг снова не виден:

1. Открой настройки разработчика.
2. Включи `USB debugging` / `Отладка по USB`.
3. Подключи телефон к компьютеру.
4. На экране телефона подтверди RSA fingerprint для отладки.
5. Если появится выбор USB-режима, выбери `File transfer` / `MTP`.

После этого нужно снова проверить:

```powershell
adb devices -l
```

Если телефон в fastboot и вдруг снова не виден:

1. Выключи телефон.
2. Зажми `Volume Down + Power`, пока не появится FASTBOOT.
3. Подключи кабель к компьютеру.
4. Лучше использовать USB-A порт, желательно USB 2.0, или другой кабель.

После этого нужно проверить:

```powershell
fastboot devices -l
```

## Ссылка на стоковую прошивку

Текущая прошивка телефона:

```text
V14.0.2.0.SJGMIXM
surya_global
Android 12
```

Официальная fastboot-ROM Xiaomi:

```text
https://bigota.d.miui.com/V14.0.2.0.SJGMIXM/surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz
```

Ожидаемый размер:

```text
4751780488 bytes
```

Recovery-ROM, менее важная для полного восстановления через fastboot:

```text
https://bigota.d.miui.com/V14.0.2.0.SJGMIXM/miui_SURYAGlobal_V14.0.2.0.SJGMIXM_9aaad01ef3_12.0.zip
```

Ожидаемый размер:

```text
2874899214 bytes
```

Скачивание fastboot-ROM начали, но остановили из-за низкой скорости. Частичный файл лежит здесь:

```text
D:\projects\pocox3\firmware\surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz
```

Он неполный: на последней проверке было только `48234496` байт.

Продолжить скачивание потом можно так:

```powershell
curl.exe -L --fail --continue-at - --output .\firmware\surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz https://bigota.d.miui.com/V14.0.2.0.SJGMIXM/surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz
```

После полной загрузки надо проверить размер и хэш.

## Подготовка к Ubuntu Touch

Важное условие: Ubuntu Touch для POCO X3 NFC `surya` нельзя ставить прямо поверх нашей текущей MIUI 14 на Android 12.

Официальный guide UBports для Xiaomi POCO X3 NFC / X3 говорит, что порт основан на Halium 10 и требует Android 10 base firmware перед установкой Ubuntu Touch.

Наш телефон сейчас:

```text
V14.0.2.0.SJGMIXM
Android 12
```

Для нашего Global `surya` нужен Android 10 fastboot firmware:

```text
V12.0.9.0.QJGMIXM
```

Ссылка на официальную fastboot-ROM Xiaomi:

```text
https://bigota.d.miui.com/V12.0.9.0.QJGMIXM/surya_global_images_V12.0.9.0.QJGMIXM_20210508.0000.00_10.0_global_1b411d7477.tgz
```

Ожидаемый размер:

```text
4813584355 bytes
```

MD5 по странице XM Firmware Updater:

```text
1b411d7477e2f1e3c45ae20037ba8808
```

UBports Installer уже скачан:

```text
D:\projects\pocox3\installers\ubports-installer_0.11.2_win_x64.exe
```

Проверка:

```text
Размер: 90978925 bytes
SHA256: E8CB3B8835A88CAD08EEBB3BD567F97D16CBEFC4BF1AC5CFB2123905CEA4B225
```

Правильный порядок установки Ubuntu Touch:

1. Скачать Android 10 fastboot-ROM `V12.0.9.0.QJGMIXM`.
2. Распаковать ROM.
3. Откатить телефон на Android 10 base firmware.
4. Не блокировать загрузчик обратно.
5. Запустить UBports Installer.
6. Перевести телефон в fastboot.
7. В installer выбрать POCO X3 NFC / X3 `surya`, stable channel, а при первой установке включить `Bootstrap` и `Wipe Userdata`.

Этот процесс сотрёт пользовательские данные на телефоне.

## Ubuntu Touch установилась

Дата: 2026-05-05.

Перед установкой мы успешно прошили Android 10 base firmware:

```text
surya_global_images_V12.0.9.0.QJGMIXM_20210508.0000.00_10.0_global_1b411d7477.tgz
```

Проверка архива:

```text
Размер: 4813584355 bytes
MD5: 1B411D7477E2F1E3C45AE20037BA8808
SHA256: 2B797845C638DD5615FA45AB4FA968E65D10C7D34AAF56E2D210EF8722671C27
```

Прошивка была распакована сюда:

```text
D:\projects\pocox3\firmware\android10-base\surya_global_images_V12.0.9.0.QJGMIXM_20210508.0000.00_10.0_global
```

Использованный скрипт:

```text
flash_all.bat
```

Важно: `flash_all_lock.bat` не использовался, загрузчик не блокировали.

Во время установки UBports Installer телефон был виден как recovery:

```text
<device-serial> recovery product:lineage_surya model:M2007J20CG device:surya
adb shell id -> uid=0(root)
ro.product.device -> surya
ro.product.name -> lineage_surya
ro.build.version.release -> 10
```

После этого Ubuntu Touch загрузилась.

После загрузки Windows видит телефон как MTP:

```text
USB -устройство MTP
USB\VID_2717&PID_FF20\<device-serial>
```

`adb` и `fastboot` в обычной загруженной Ubuntu Touch сейчас пустые, это нормально.

Следующие шаги для серверного режима:

1. Пройти первичную настройку Ubuntu Touch на телефоне.
2. Подключить Wi-Fi.
3. Включить Developer Mode / SSH, если доступно в настройках.
4. Узнать IP телефона.
5. Подключиться с компьютера по SSH или поставить/открыть Terminal на телефоне.
6. Проверить, что доступно для серверных задач: `uname`, свободное место, writable areas, пакетная модель, контейнеры/Libertine.

## SSH включен

Дата: 2026-05-05.

После включения Developer Mode появился ADB-доступ пользователем `phablet`.

Состояние системы:

```text
Пользователь: phablet
Hostname: ubuntu-phablet
Ubuntu: 24.04.4 LTS
Kernel: 4.14.221-perf+
Wi-Fi IP на момент настройки: <phone-lan-ip-old>
```

SSH-сервис включен:

```text
systemctl enable --now ssh
ssh.service active
порт 22 слушает на 0.0.0.0 и [::]
```

Вход по паролю через SSH выключен, работает вход по ключу.

На телефон добавлен публичный ключ компьютера:

```text
C:\Users\<windows-user>\.ssh\<private-key-name>.pub
```

На телефоне он лежит здесь:

```text
/home/phablet/.ssh/authorized_keys
```

Команда подключения с этого компьютера:

```powershell
ssh -i $env:USERPROFILE\.ssh\<private-key-name> -o IdentitiesOnly=yes phablet@<phone-lan-ip-old>
```

Если IP изменится, его можно посмотреть так:

```powershell
adb shell "ip -br addr show wlan0"
```

## Xray для VLESS установлен

Дата: 2026-05-05.

Установлен `Xray-core`, это консольный движок, который поддерживает VLESS.

Источник:

```text
https://github.com/XTLS/Xray-core
```

Скачанный официальный релиз:

```text
Xray-linux-arm64-v8a.zip
version: v26.3.27
SHA256: 4D30283AE614E3057F730F67CD088A42BE6FDF91F8639D82CB69E48CDE80413C
```

Хэш совпал с официальным `.dgst`.

На телефоне Xray лежит здесь:

```text
/home/phablet/.local/opt/xray
```

Конфиг:

```text
/home/phablet/.config/xray/config.json
```

Systemd user service:

```text
/home/phablet/.config/systemd/user/xray.service
```

Сервис включен и запущен:

```text
systemctl --user status xray
active (running)
```

Сейчас открыты локальные прокси на самом телефоне:

```text
SOCKS: 127.0.0.1:10808
HTTP:  127.0.0.1:10809
```

Важно: текущий конфиг пока временный, outbound идёт напрямую (`freedom`). Это ещё не настоящий VLESS-туннель. Чтобы включить реальный VLESS, надо заменить outbound в config.json на данные сервера из `vless://...` ссылки.

Команды управления:

```bash
systemctl --user status xray
systemctl --user restart xray
systemctl --user stop xray
```

Обновление: VLESS-конфиг уже применён.

Проверка прошла успешно:

```powershell
adb forward tcp:10808 tcp:10808
curl.exe --socks5-hostname 127.0.0.1:10808 https://api.ipify.org
```

Ответ был IP VLESS-сервера, значит туннель работает.

Саму VLESS-ссылку и секретные параметры я в заметки не записывал.

## Системный proxy включен

Дата: 2026-05-05.

Xray теперь прописан как системный proxy в Ubuntu Touch/Lomiri:

```text
HTTP:  127.0.0.1:10809
HTTPS: 127.0.0.1:10809
SOCKS: 127.0.0.1:10808
```

Проверенные настройки:

```text
org.gnome.system.proxy mode 'manual'
org.gnome.system.proxy.http host '127.0.0.1'
org.gnome.system.proxy.http port 10809
org.gnome.system.proxy.https host '127.0.0.1'
org.gnome.system.proxy.https port 10809
org.gnome.system.proxy.socks host '127.0.0.1'
org.gnome.system.proxy.socks port 10808
```

Также добавлен файл переменных окружения:

```text
/home/phablet/.config/environment.d/10-xray-proxy.conf
```

Он задаёт:

```text
http_proxy=http://127.0.0.1:10809/
https_proxy=http://127.0.0.1:10809/
all_proxy=socks5h://127.0.0.1:10808/
```

и такие же uppercase-переменные.

Важно: это именно системный proxy, а не полноценный VPN/TUN. Приложения, которые уважают proxy-настройки системы или переменные окружения, пойдут через Xray. Приложения, которые игнорируют proxy, могут ходить напрямую.

Отключить proxy:

```bash
gsettings set org.gnome.system.proxy mode none
rm -f ~/.config/environment.d/10-xray-proxy.conf
systemctl --user unset-environment http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY no_proxy NO_PROXY
```

## Фон экрана блокировки

Дата: 2026-05-05.

Экран блокировки в Ubuntu Touch делает Lomiri Greeter. Его фон задаётся настройкой:

```bash
gsettings get com.lomiri.Shell.Greeter background-picture-uri
```

Мы поставили новый фон:

```text
/home/phablet/Pictures/pocox3-lockscreen.png
```

Текущая настройка:

```text
file:///home/phablet/Pictures/pocox3-lockscreen.png
```

Исходное значение сохранено на телефоне:

```text
/home/phablet/.config/pocox3/greeter-background-picture-uri.before
```

Откат на исходный фон:

```bash
gsettings set com.lomiri.Shell.Greeter background-picture-uri 'file:///usr/share/backgrounds/lomiri-default-background.png'
```

## Изменение часов на экране блокировки

Дата: 2026-05-05.

Файл часов Greeter:

```text
/usr/share/lomiri/Greeter/Clock.qml
```

Сделаны бэкапы:

```text
D:\projects\pocox3\backups\lomiri-greeter-20260505-151123\Clock.qml
/home/phablet/.config/pocox3/lomiri-greeter-backups/Clock.qml.before
/usr/share/lomiri/Greeter/Clock.qml.pocox3-before
```

Что изменено:

```text
spacing: units.gu(0.5) -> units.gu(0.6)
font.pixelSize: units.gu(7.5) -> units.gu(6.8)
добавлена подпись: POCO X3 server
```

После изменения Greeter перезапущен:

```bash
systemctl --user restart lomiri-full-greeter.service
```

Сервис запустился:

```text
lomiri-full-greeter.service active (running)
lomiri --mode=full-greeter
```

Rootfs после правки возвращён в read-only:

```text
/dev/mapper/system on / type ext4 (ro,...)
```

Откат:

```bash
printf '%s\n' '<sudo-password>' | sudo -S mount -o remount,rw /
printf '%s\n' '<sudo-password>' | sudo -S cp /usr/share/lomiri/Greeter/Clock.qml.pocox3-before /usr/share/lomiri/Greeter/Clock.qml
printf '%s\n' '<sudo-password>' | sudo -S chown root:root /usr/share/lomiri/Greeter/Clock.qml
printf '%s\n' '<sudo-password>' | sudo -S chmod 644 /usr/share/lomiri/Greeter/Clock.qml
systemctl --user restart lomiri-full-greeter.service
printf '%s\n' '<sudo-password>' | sudo -S mount -o remount,ro /
```

## Статусная строка из файла status_text

Дата: 2026-05-05.

Создан файл:

```text
/home/phablet/status_text
```

Содержимое:

```text
hello world
```

`Clock.qml` изменён так, что нижняя подпись читает этот файл:

```text
file:///home/phablet/status_text
```

Если файл пустой или не прочитан, fallback остаётся:

```text
POCO X3 server
```

Обновление происходит по таймеру раз в 10 секунд, то есть можно менять текст командой:

```bash
echo "new text" > ~/status_text
```

Бэкап перед этим изменением:

```text
D:\projects\pocox3\backups\lomiri-greeter-status-text-20260505-152835\Clock.qml.before-status-text
/usr/share/lomiri/Greeter/Clock.qml.pocox3-before-status-text
```

Greeter после изменения перезапустился успешно:

```text
lomiri-full-greeter.service active
```

В журнале есть предупреждение Qt:

```text
XMLHttpRequest: Using GET on a local file is dangerous and will be disabled by default in a future Qt version.
```

То есть сейчас работает, но для более долговечного решения лучше будет сделать отдельный маленький service/provider вместо чтения файла напрямую из QML.

Откат к предыдущей версии с фиксированной строкой `POCO X3 server`:

```bash
printf '%s\n' '<sudo-password>' | sudo -S mount -o remount,rw /
printf '%s\n' '<sudo-password>' | sudo -S cp /usr/share/lomiri/Greeter/Clock.qml.pocox3-before-status-text /usr/share/lomiri/Greeter/Clock.qml
printf '%s\n' '<sudo-password>' | sudo -S chown root:root /usr/share/lomiri/Greeter/Clock.qml
printf '%s\n' '<sudo-password>' | sudo -S chmod 644 /usr/share/lomiri/Greeter/Clock.qml
systemctl --user restart lomiri-full-greeter.service
printf '%s\n' '<sudo-password>' | sudo -S mount -o remount,ro /
```

## Статусная строка через локальный сервис

Дата: 2026-05-05.

Вместо прямого чтения `file:///home/phablet/status_text` сделан нормальный локальный HTTP-сервис.

Сервис:

```text
/home/phablet/.local/bin/pocox3-status-server
/home/phablet/.config/systemd/user/pocox3-status-server.service
```

Он читает:

```text
/home/phablet/status_text
```

И отдаёт:

```text
http://127.0.0.1:8765/status
```

Проверка:

```bash
wget -qO- http://127.0.0.1:8765/status
```

Ответ:

```text
hello world
```

`Clock.qml` теперь читает именно этот HTTP endpoint:

```text
http://127.0.0.1:8765/status
```

Greeter реально обращается к сервису. Лог запросов:

```text
/home/phablet/.local/share/pocox3-status-server/access.log
```

Проверка показала запросы:

```text
127.0.0.1 /status 'hello world'
```

Управление сервисом:

```bash
systemctl --user status pocox3-status-server.service
systemctl --user restart pocox3-status-server.service
```

Изменить текст:

```bash
echo "new text" > ~/status_text
```

Greeter обновляет строку примерно раз в 10 секунд.

## C status server и автообновление status_text

Дата: 2026-05-05.

Python HTTP server заменён на маленький C-сервер.

Исходники на ПК:

```text
D:\projects\pocox3\vpn\pocox3-status-server.c
D:\projects\pocox3\vpn\pocox3-status-updater.sh
D:\projects\pocox3\vpn\pocox3-status-updater.service
D:\projects\pocox3\vpn\pocox3-status-updater.timer
```

На телефоне:

```text
/home/phablet/.local/bin/pocox3-status-server
/home/phablet/.local/bin/pocox3-status-updater
/home/phablet/.config/systemd/user/pocox3-status-server.service
/home/phablet/.config/systemd/user/pocox3-status-updater.service
/home/phablet/.config/systemd/user/pocox3-status-updater.timer
```

C-бинарник:

```text
размер: 66K
слушает: 127.0.0.1:8765
читает: /home/phablet/status_text
```

Проверка:

```bash
wget -qO- http://127.0.0.1:8765/status
```

Ответ:

```text
IP <phone-lan-ip-old> | SSH on | Bat 88% | VPN on
```

Updater timer включён и обновляет `~/status_text` каждые 30 секунд:

```text
IP <адрес> | SSH <on/off> | Bat <процент> | VPN <on/off>
```

Обновление: добавлена вторая строка со свободной RAM и свободным местом на диске.

Текущий формат:

```text
IP <phone-lan-ip-old> | SSH on | Bat 88% | VPN on
RAM 4.14 GB free | Disk 98.00 GB free
```

Частота обновления:

```text
основная строка: каждые 30 секунд
RAM: не чаще одного раза в 15 секунд
Disk: не чаще одного раза в 10 минут
```

Кэш значений:

```text
/home/phablet/.cache/pocox3-status/ram
/home/phablet/.cache/pocox3-status/disk
```

Проверить:

```bash
systemctl --user status pocox3-status-server.service
systemctl --user status pocox3-status-updater.timer
cat ~/status_text
```

Для сборки временно ставились `gcc`, `make`, `libc6-dev`, затем они были удалены через `apt purge`/`autoremove`. Позже решили оставить компилятор на телефоне для дальнейших экспериментов, поэтому пакеты установлены обратно:

```text
gcc             4:13.2.0-7ubuntu1
libc6-dev:arm64 2.39-0ubuntu8.7
make            4.3-4.1build2
```

Проверка:

```bash
gcc --version
make --version
```

Сервисы после повторной установки компилятора остались активны:

```text
pocox3-status-server.service active
pocox3-status-updater.timer active
xray active
```

Важно: после установки/удаления компилятора обновились runtime-библиотеки `libgcc/libstdc++`, старые версии сейчас удерживаются запущенными процессами. Поэтому `/` временно остался `rw` и не remount'ится в `ro` до перезагрузки:

```text
mount: /: mount point is busy
```

После перезагрузки нужно проверить:

```bash
findmnt -no OPTIONS /
systemctl --user is-active pocox3-status-server.service pocox3-status-updater.timer
```

## Правый отступ верхней панели

Дата: 2026-05-05.

Проблема: у POCO X3 NFC экран со скруглениями и камерой вверху, из-за чего часть верхней панели/шторки может выглядеть неаккуратно.

Штатной настройки `notch`, `cutout`, `safe area`, `rounded corners` в `gsettings` и `/etc/deviceinfo/devices/surya.yaml` не найдено.

Сделан мягкий QML-хак: добавлен правый отступ для блока индикаторов.

Файл:

```text
/usr/share/lomiri/Panel/Panel.qml
```

Изменение:

```qml
PanelMenu {
    id: __indicators
    objectName: "indicators"

    anchors {
        top: parent.top
        right: parent.right
        rightMargin: units.dp(20)
    }
}
```

`units.dp(20)` — 20 density-independent pixels в системе Qt/Lomiri.

Бэкапы:

```text
D:\projects\pocox3\backups\lomiri-panel-20260505-163934\Panel.qml
/usr/share/lomiri/Panel/Panel.qml.pocox3-before-right-margin
```

После изменения перезапущен:

```bash
systemctl --user restart lomiri-full-greeter.service
```

## Debug overlay для камеры в верхней панели

Дата: 2026-05-05.

Добавлен красный круг поверх верхней панели, чтобы прицелиться в положение фронтальной камеры и потом сделать нормальную safe area.

Файл:

```text
/usr/share/lomiri/Panel/Panel.qml
```

Бэкапы:

```text
D:\projects\pocox3\backups\lomiri-panel-camera-overlay-20260505-165007\Panel.qml.before-camera-overlay
/usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-overlay
```

Добавленные параметры:

```qml
property bool pocox3CameraDebugOverlay: true
property real pocox3CameraDiameter: units.dp(25)
property real pocox3CameraCenterX: width / 2
property real pocox3CameraCenterY: units.dp(22.5)
```

Добавленный элемент:

```qml
Rectangle {
    id: pocox3CameraDebugCircle
    objectName: "pocox3CameraDebugCircle"

    visible: root.pocox3CameraDebugOverlay
    width: root.pocox3CameraDiameter
    height: root.pocox3CameraDiameter
    radius: width / 2
    x: root.pocox3CameraCenterX - width / 2
    y: root.pocox3CameraCenterY - height / 2
    z: 1000
    color: "#d00000"
    opacity: 0.78
    border.color: "white"
    border.width: units.dp(1)
}
```

После изменения перезапущен:

```bash
systemctl --user restart lomiri-full-greeter.service
```

Проверка:

```text
lomiri-full-greeter.service active
pocox3-status-server.service active
pocox3-status-updater.timer active
xray active
```

Чтобы двигать круг, менять:

```text
pocox3CameraCenterX
pocox3CameraCenterY
pocox3CameraDiameter
```

После первой проверки круг был слишком большим, но нижняя граница была идеальной. Поэтому диаметр уменьшен примерно в 1.5 раза: `34dp -> 23dp`, а центр опущен до `23.5dp`, чтобы нижняя граница осталась на прежнем месте. Затем диаметр увеличен до `25dp` с сохранением нижней границы на месте, поэтому центр стал `22.5dp`.

После совпадения круга с камерой добавлена рабочая safe area. Первая версия ограничивала `__indicators.overFlowWidth`, поэтому иконки, доходившие до камеры, исчезали. Это оказалось не тем поведением.

Текущая версия возвращает нормальный `overFlowWidth` и делает gap не через сдвиг всего делегата, а через расширение ячейки конкретного индикатора. Если горизонтальный диапазон индикатора пересекает зону камеры, его ячейка получает дополнительную ширину, а содержимое внутри `IndicatorItem.qml` смещается к ближайшей стороне. Идея: создать пустой промежуток под камерой, не сдвигая часы и весь ряд.

Запас safe area увеличен с `2dp` до `10dp`, потому что один индикатор, вероятно геопозиция, всё ещё попадал под красный круг.

Был неудачный промежуточный вариант: `transform: Translate` срабатывал слишком широко, из-за чего сместились даже часы, а часть иконок всё равно попадала под камеру. Он заменён на spacer-подход через расширение ячейки индикатора.

Бэкапы перед этим изменением:

```text
D:\projects\pocox3\backups\lomiri-panel-camera-safe-area-20260505-170801\Panel.qml.before-safe-area
/usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-safe-area
D:\projects\pocox3\backups\lomiri-panel-camera-gap-20260505-171204\Panel.qml.before-camera-gap
/usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-gap
D:\projects\pocox3\backups\lomiri-panel-camera-spacer-20260505-172529\Panel.qml.before-camera-spacer
D:\projects\pocox3\backups\lomiri-panel-camera-spacer-20260505-172529\IndicatorItem.qml.before-camera-spacer
/usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-spacer
/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml.pocox3-before-camera-spacer
```

Например, ниже на 4dp:

```qml
property real pocox3CameraCenterY: units.dp(22)
```

Отключить видимость круга, не удаляя код:

```qml
property bool pocox3CameraDebugOverlay: false
```

Откат:

```bash
printf '%s\n' '<sudo-password>' | sudo -S mount -o remount,rw /
printf '%s\n' '<sudo-password>' | sudo -S cp /usr/share/lomiri/Panel/Panel.qml.pocox3-before-camera-overlay /usr/share/lomiri/Panel/Panel.qml
printf '%s\n' '<sudo-password>' | sudo -S chown root:root /usr/share/lomiri/Panel/Panel.qml
printf '%s\n' '<sudo-password>' | sudo -S chmod 644 /usr/share/lomiri/Panel/Panel.qml
systemctl --user restart lomiri-full-greeter.service
```

Проверка:

```text
lomiri-full-greeter.service active
pocox3-status-server.service active
pocox3-status-updater.timer active
xray active
```

Откат:

```bash
printf '%s\n' '<sudo-password>' | sudo -S mount -o remount,rw /
printf '%s\n' '<sudo-password>' | sudo -S cp /usr/share/lomiri/Panel/Panel.qml.pocox3-before-right-margin /usr/share/lomiri/Panel/Panel.qml
printf '%s\n' '<sudo-password>' | sudo -S chown root:root /usr/share/lomiri/Panel/Panel.qml
printf '%s\n' '<sudo-password>' | sudo -S chmod 644 /usr/share/lomiri/Panel/Panel.qml
systemctl --user restart lomiri-full-greeter.service
```

## Что ещё надо сохранить

Есть два вида бэкапа.

Первый: скачать точную официальную fastboot-ROM той же версии MIUI и региона. Это основной способ вернуться на сток.

Второй: снять дампы уникальных разделов телефона. Они важны, потому что там могут быть калибровки, сетевые данные, Wi-Fi/Bluetooth/NFC и другое устройство-специфичное содержимое.

Минимально важные разделы уже сохранены:

```text
persist
modemst1
modemst2
fsg
fsc
bluetooth
```

Их нельзя выкладывать публично.

## Что я сделаю, когда телефон появится в adb

Сначала соберу безопасную информацию:

```powershell
adb shell getprop ro.product.device
adb shell getprop ro.product.model
adb shell getprop ro.build.version.incremental
adb shell getprop ro.miui.ui.version.name
adb shell getprop ro.boot.hwversion
adb shell getprop ro.boot.verifiedbootstate
adb shell getprop ro.boot.flash.locked
```

Потом сохраню полный список свойств и разделов в папку бэкапа:

```powershell
adb shell getprop
adb shell cat /proc/partitions
adb shell ls -l /dev/block/bootdevice/by-name
```

Проверено: в обычном Android снять дампы разделов не получается.

Причина:

```text
adb shell id -> uid=2000(shell)
su -> inaccessible or not found
критичные /dev/block/... имеют права brw------- root root
```

То есть нужен запуск кастомного recovery или root/recovery shell.

## Как будет выглядеть бэкап из recovery

В recovery можно будет выполнить:

```sh
mkdir -p /sdcard/backup_partitions
dd if=/dev/block/bootdevice/by-name/persist of=/sdcard/backup_partitions/persist.img bs=4M
dd if=/dev/block/bootdevice/by-name/modemst1 of=/sdcard/backup_partitions/modemst1.img bs=4M
dd if=/dev/block/bootdevice/by-name/modemst2 of=/sdcard/backup_partitions/modemst2.img bs=4M
dd if=/dev/block/bootdevice/by-name/fsg of=/sdcard/backup_partitions/fsg.img bs=4M
dd if=/dev/block/bootdevice/by-name/fsc of=/sdcard/backup_partitions/fsc.img bs=4M
dd if=/dev/block/bootdevice/by-name/bluetooth of=/sdcard/backup_partitions/bluetooth.img bs=4M
```

Потом с компьютера:

```powershell
adb pull /sdcard/backup_partitions .\backup_partitions
```

Важно: старый Windows PowerShell лучше не использовать для прямого бинарного стрима через `adb exec-out ... > file.img`. Надёжнее использовать `adb pull`, `cmd.exe`, Git Bash или WSL.

## Главные правила безопасности

- Не стирать и не прошивать разделы, пока не сохранены уникальные разделы.
- Не блокировать загрузчик обратно на нестоковой прошивке.
- Не путать `surya` и `karna`.
- Не путать регион прошивки: Global, EEA, India, Russia и т.д.
- Сначала бэкап, потом эксперименты.

## Итог по safe area камеры

На 2026-05-05 активное состояние верхней панели снова такое: есть только красный debug-круг камеры (`25dp`, центр `22.5dp`) и ранее сделанный правый отступ панели. Safe-area логика, `transform` и spacer-подход отключены, потому что они ломали расположение часов/иконок или создавали слишком большой правый отступ.

## Текущий эксперимент safe area: пустая иконка

На 2026-05-05 состояние с совпавшим красным кругом сохранено отдельным known-good бэкапом:

```text
D:\projects\pocox3\backups\lomiri-panel-known-good-camera-circle-20260505-173719\Panel.qml.known-good-camera-circle
D:\projects\pocox3\backups\lomiri-panel-known-good-camera-circle-20260505-173719\IndicatorItem.qml.known-good-stock
/usr/share/lomiri/Panel/Panel.qml.pocox3-known-good-camera-circle
/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml.pocox3-known-good-camera-circle
```

Новая попытка safe area сделана не через общий сдвиг и не через `overFlowWidth`, а через «пустую иконку»: `IndicatorItem.qml` получил свойства `pocox3LeadingSpacer` и `pocox3TrailingSpacer`, а `Panel.qml` добавляет `pocox3TrailingSpacer: units.dp(25)` только для `ayatana-indicator-messages`. По QML-геометрии именно между `ayatana-indicator-messages` и `ayatana-indicator-display` проходит зона камеры. Если визуально зазор слишком маленький или большой, менять надо `pocox3CameraSpacerWidth` в `/usr/share/lomiri/Panel/Panel.qml`.

Бэкап перед этой попыткой:

```text
D:\projects\pocox3\backups\lomiri-panel-camera-empty-icon-spacer-20260505-174057
/usr/share/lomiri/Panel/Panel.qml.pocox3-before-empty-icon-spacer
/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml.pocox3-before-empty-icon-spacer
```

## Обновление safe area: spacer справа от display

После просмотра правильного скриншота через системный Mir socket стало видно: первый spacer был левее красного круга. Рабочий вариант сейчас такой:

```qml
property real pocox3CameraSpacerWidth: units.dp(40)

pocox3TrailingSpacer: root.pocox3CameraSpacerEnabled &&
                      !expanded &&
                      identifier == "ayatana-indicator-display"
                      ? root.pocox3CameraSpacerWidth
                      : 0
```

То есть пустое место добавлено не к `ayatana-indicator-messages`, а справа от `ayatana-indicator-display`. На скриншоте красный круг стал пустым: `display` оказался левее круга, `location` правее.

Правильный способ снять скриншот Lomiri-панели:

```bash
busctl --system call com.canonical.Unity.Screen /com/canonical/Unity/Screen com.canonical.Unity.Screen setScreenPowerMode si bright 4
mirscreencast --mir-socket-file /run/mir_socket -n 1 -f /home/phablet/shot-system-default.rgba
```

Важно: `/run/user/32011/mir_socket_trusted` отдавал чёрные/all-zero кадры, потому что это не тот слой compositor для видимой панели.

## Повторное включение spacer

После того как PIN-клавиатура снова заработала, 2026-05-05 мы повторно включили удачный вариант safe area: `pocox3TrailingSpacer` на `ayatana-indicator-display`, `pocox3CameraSpacerWidth: units.dp(40)`. Перед повтором сделан свежий бэкап:

```text
D:\projects\pocox3\backups\lomiri-panel-before-retry-empty-icon-spacer-20260505-194556
```

Чтобы не загнать клавиатуру в systemd rate limit, применяли аккуратную последовательность: остановить `maliit-server`, обновить QML, сбросить failed state, перезапустить `lomiri-full-greeter`, подождать несколько секунд, затем запустить `maliit-server`. После этого `lomiri-full-greeter`, `maliit-server`, status server, updater timer и `xray` были `active`.

## Known-good safe area сохранена

Дата: 2026-05-05.

Сохранили текущее рабочее состояние после проверки: lockscreen работает, PIN-клавиатура появляется, зазор под камерой работает.

Активные параметры:

```qml
property bool pocox3CameraDebugOverlay: true
property real pocox3CameraDiameter: units.dp(25)
property real pocox3CameraCenterY: units.dp(22.5)
property bool pocox3CameraSpacerEnabled: true
property real pocox3CameraSpacerWidth: units.dp(40)
```

Safe area сделана через пустой хвост справа от `ayatana-indicator-display`:

```qml
pocox3TrailingSpacer: root.pocox3CameraSpacerEnabled &&
                      !expanded &&
                      identifier == "ayatana-indicator-display"
                      ? root.pocox3CameraSpacerWidth
                      : 0
```

Локальный known-good бэкап:

```text
D:\projects\pocox3\backups\lomiri-panel-known-good-safe-area-20260505-194839
```

Внутри сохранены `Panel.qml`, `IndicatorItem.qml`, полный скриншот, crop верхней панели и `SHA256SUMS.txt`.

На телефоне помеченные копии:

```text
/usr/share/lomiri/Panel/Panel.qml.pocox3-known-good-safe-area
/usr/share/lomiri/Panel/Indicators/IndicatorItem.qml.pocox3-known-good-safe-area
```

Проверенные активные сервисы после сохранения:

```text
lomiri-full-greeter.service
maliit-server.service
pocox3-status-server.service
pocox3-status-updater.timer
xray.service
```

## Deep sleep и пробуждение по таймеру

Проверено на телефоне 2026-05-05:

- Ubuntu Touch работает на ядре `4.14.221-perf+`.
- Systemd версии `255`.
- Есть RTC `/dev/rtc0`.
- Для RTC включён wakeup: `/sys/class/rtc/rtc0/device/power/wakeup` показывает `enabled`.
- Есть утилита `/usr/sbin/rtcwake`.
- `sudo rtcwake -m show` работает.
- `sudo rtcwake -m no -s 120` успешно ставит одноразовый будильник пробуждения; `sudo rtcwake -m disable` его очищает.

Вывод: в deep sleep обычные Linux-программы не продолжают выполняться. Они не работают медленнее, они стоят на паузе до пробуждения. Но можно заранее поставить аппаратный будильник через RTC/PMIC. Когда он сработает, телефон выйдет из suspend, Linux продолжит работу, и уже тогда сервис сможет выполнить обычную логику.

Команды для ручной проверки:

```bash
sudo rtcwake -m show
sudo rtcwake -m no -s 600
sudo rtcwake -m disable
cat /sys/class/rtc/rtc0/device/power/wakeup
```

Для периодической задачи раз в 10 минут схема такая: сервис просыпается, делает короткую работу, обновляет статус, ставит следующий RTC-будильник через `rtcwake -m no -s 600`, после чего repowerd может снова увести телефон в suspend. RTC-будильник одноразовый, поэтому его надо переустанавливать после каждого запуска.

## Hotspot direct без VPN

Дата: 2026-05-05.

Первый эксперимент для режима маленького роутера сделан без VPN: телефон остается подключенным к внешнему Wi-Fi через `wlan0` и одновременно поднимает свою точку доступа на отдельном интерфейсе `ap0`.

Параметры точки:

```text
SSID: POCOX3-DIRECT
Пароль WPA2: <hotspot-passphrase>
Адрес телефона в hotspot-сети: 10.42.23.1
DHCP: 10.42.23.10 - 10.42.23.100
Uplink: wlan0
```

Что уже работает:

- `hostapd` установлен.
- `ap0` поднят как AP.
- `dnsmasq` выдает DHCP/DNS на `ap0`.
- `net.ipv4.ip_forward = 1`.
- NAT настроен из `10.42.23.0/24` в `wlan0`.
- SSH по старому адресу `<phone-lan-ip-old>` после запуска не отвалился.
- Сам телефон продолжает ходить наружу через текущий Wi-Fi.
- Включен suspend-blocker, чтобы телефон не ушел в deep sleep во время router-теста.

Скрипты на телефоне:

```bash
sudo /home/phablet/.local/share/pocox3-router/status-direct.sh
sudo /home/phablet/.local/share/pocox3-router/stop-direct.sh
sudo /home/phablet/.local/share/pocox3-router/start-direct.sh
sudo /home/phablet/.local/share/pocox3-router/confirm-direct.sh
```

Подтверждено клиентом:

- Клиент подключился к `POCOX3-DIRECT`.
- Клиент получил адрес `10.42.23.85`, hostname `<test-client-hostname>`.
- Интернет у клиента работает.
- В `hostapd` клиент виден как авторизованная station.
- Счетчики `iptables` для forward/NAT растут, значит трафик реально идет через телефон.

Итог: первый слой роутера работает: внешний Wi-Fi на `wlan0`, своя точка на `ap0`, DHCP/DNS и direct NAT.

## Proxy через VLESS для клиентов точки

Дата: 2026-05-05.

Добавлен следующий слой: клиенты `POCOX3-DIRECT` могут вручную включить proxy и ходить через текущий Xray/VLESS.

Параметры proxy:

```text
HTTP proxy:  10.42.23.1:10811
SOCKS5:      10.42.23.1:10810
Логин/пароль: не нужны
```

Что сделано:

- В Xray добавлены inbounds `socks-ap` и `http-ap`.
- Xray прошел проверку конфига и перезапущен.
- Доступ к proxy-портам закрыт со стороны внешнего Wi-Fi и разрешен только из hotspot-сети `10.42.23.0/24` через `ap0`.
- Старый локальный proxy на телефоне продолжает работать, outbound VLESS живой.

Проверено на Google Pixel 8:

- Pixel 8 подключен к `POCOX3-DIRECT`.
- В настройках этой Wi-Fi сети включен ручной HTTP proxy:
  - hostname: `10.42.23.1`
  - port: `10811`
- Пользователь подтвердил, что всё заработало.

Итог: второй слой работает. Клиенты hotspot-а могут ходить через VLESS при ручной настройке proxy. Следующий шаг - transparent proxy, чтобы клиентам не нужно было прописывать proxy вручную.

## Transparent TCP через VLESS

Дата: 2026-05-05.

Включен следующий экспериментальный слой: TCP-трафик клиентов `POCOX3-DIRECT` автоматически перенаправляется в Xray/VLESS без ручной настройки proxy.

Что включено:

- Xray inbound `transparent-tcp-ap` на порту `12345`.
- `iptables` NAT chain `POCOX3_TPROXY_TCP`.
- TCP от клиентов `ap0` редиректится в Xray, кроме локальных/private/multicast адресов.
- Порт `12345` закрыт от внешнего Wi-Fi и доступен только из hotspot-сети.
- `udp/443` заблокирован для клиентов точки, чтобы браузеры не обходили TCP через QUIC/HTTP3.

Команды:

```bash
sudo /home/phablet/.local/share/pocox3-router/status-transparent-tcp.sh
sudo /home/phablet/.local/share/pocox3-router/stop-transparent-tcp.sh
sudo /home/phablet/.local/share/pocox3-router/start-transparent-tcp.sh
sudo /home/phablet/.local/share/pocox3-router/stop-block-quic.sh
sudo /home/phablet/.local/share/pocox3-router/start-block-quic.sh
```

Проверено на Pixel 8:

- В настройках Wi-Fi сети `POCOX3-DIRECT` ручной proxy отключен: `Proxy -> None`.
- `https://api.ipify.org` без ручного proxy показывает `<vpn-external-ip>`.
- Значит transparent TCP через Xray/VLESS работает для обычного TCP web-трафика.

Ограничение: это только transparent TCP. DNS сейчас идет через `dnsmasq` напрямую, а UDP в целом пока не проксируется; отдельно заблокирован только `udp/443`, чтобы браузеры не уходили в QUIC.

## Списки direct/vpn

Дата: 2026-05-05.

Добавлены списки для split routing: можно указывать, какие домены/IP должны идти напрямую, а какие через VLESS/VPN.

Файлы правил:

```text
/home/phablet/.local/share/pocox3-router/rules/default-policy.txt
/home/phablet/.local/share/pocox3-router/rules/direct-domains.txt
/home/phablet/.local/share/pocox3-router/rules/vpn-domains.txt
/home/phablet/.local/share/pocox3-router/rules/direct-ips.txt
/home/phablet/.local/share/pocox3-router/rules/vpn-ips.txt
```

Текущая политика:

```text
default-policy.txt = vpn
```

Это значит: всё, что не попало в direct-списки, идет через VLESS/VPN.

После изменения правил применить:

```bash
/home/phablet/.local/share/pocox3-router/apply-routing-rules.sh
```

Посмотреть текущие правила:

```bash
/home/phablet/.local/share/pocox3-router/status-routing-rules.sh
```

Canary-проверка:

- В `direct-domains.txt` добавлен `domain:ifconfig.me`.
- Через Xray этот домен показывает direct-uplink IP `<direct-uplink-ip>`.
- `api.ipify.org` продолжает показывать VPN IP `<vpn-external-ip>`.

Значит split routing по спискам работает.

## UDP через TPROXY

Дата: 2026-05-05.

Добавлен экспериментальный UDP transparent слой.

Что включено:

- Xray inbound `transparent-udp-ap` на UDP-порту `12346`.
- `iptables` mangle chain `POCOX3_TPROXY_UDP`.
- `ip rule`/table `100` для локальной доставки TPROXY-пакетов в Xray.
- UDP клиентов `ap0` прокидывается в Xray, кроме private/local/multicast адресов.
- `udp/12346` закрыт от внешней Wi-Fi-сети.
- Блокировка `udp/443`, которую мы использовали против QUIC, снята.

Команды:

```bash
sudo /home/phablet/.local/share/pocox3-router/status-transparent-udp.sh
sudo /home/phablet/.local/share/pocox3-router/stop-transparent-udp.sh
sudo /home/phablet/.local/share/pocox3-router/start-transparent-udp.sh
```

Текущий статус: UDP TPROXY включен, но пока не подтвержден реальным UDP-трафиком клиента. Счетчики нулевые, потому что Pixel в проверке почти весь внешний трафик дал как TCP, а DNS к `10.42.23.1` обслуживается `dnsmasq` и специально исключен из TPROXY.

DNS-ограничение: DNS клиентов сейчас идет на `dnsmasq` телефона, а upstream-запросы `dnsmasq` пока идут напрямую. Для DNS через VPN нужен отдельный следующий слой: Xray DNS/DoH proxy или sing-box/TUN.

## Web UI для списков

Дата: 2026-05-05.

Добавлена web-панель для удобного редактирования списков direct/vpn прямо с телефона или с клиента hotspot-а.

Адрес:

```text
http://10.42.23.1:8790
```

Также с самого POCO:

```text
http://127.0.0.1:8790
```

Логин:

```text
username: admin
password: <router-ui-password>
```

Авторизация сделана обычной HTML-формой, не системным модальным окном браузера:

- открыть страницу;
- ввести username/password в самой странице;
- после входа сервер ставит cookie;
- выйти можно по ссылке `logout`.

Что умеет:

- менять default policy: `VPN` или `Direct`;
- редактировать direct domains;
- редактировать VPN domains;
- редактировать direct IPs;
- редактировать VPN IPs;
- `Save only`: только сохранить файлы;
- `Save & Apply`: сохранить и применить через Xray config test/restart;
- показать текущие routing rules/status.

Сервис:

```bash
systemctl --user status pocox3-router-ui.service
systemctl --user restart pocox3-router-ui.service
```

Безопасность:

- порт `8790` доступен с `127.0.0.1` и из hotspot-сети `10.42.23.0/24`;
- со стороны внешней Wi-Fi сети `<phone-lan-ip-old>:8790` порт заблокирован firewall-ом;
- без логина/пароля сервер показывает HTML-форму входа.

Проверено:

- web UI открывается с правильным логином;
- вход через HTML-форму ставит cookie;
- `/status` работает;
- `Save only` создает backup;
- `Save & Apply` возвращает `Configuration OK`;
- Xray после применения остается active.

## Обновление точки доступа после переезда в другую сеть

Дата: 2026-05-06.

Телефон теперь подключен к внешней Wi-Fi сети с новым адресом:

```text
wlan0: <phone-lan-ip>/24
gateway: <lan-gateway-ip>
```

SSH с компьютера:

```powershell
ssh -i $env:USERPROFILE\.ssh\<private-key-name> -o IdentitiesOnly=yes -o BatchMode=yes phablet@<phone-lan-ip>
```

Пароль точки доступа изменен:

```text
SSID: POCOX3-DIRECT
WPA2 password: <hotspot-passphrase>
AP address: 10.42.23.1/24
DHCP: 10.42.23.10 - 10.42.23.100
```

Перед заменой конфиг `hostapd` сохранен на телефоне:

```text
/home/phablet/.local/share/pocox3-router/hostapd.conf.pocox3-before-passphrase-20260506
```

После смены пароля полностью перезапущен router stack:

```bash
sudo /home/phablet/.local/share/pocox3-router/start-direct.sh
sudo /home/phablet/.local/share/pocox3-router/confirm-direct.sh
sudo /home/phablet/.local/share/pocox3-router/start-transparent-tcp.sh
sudo /home/phablet/.local/share/pocox3-router/start-transparent-udp.sh
```

Проверено:

- `ap0` поднят как `10.42.23.1/24`;
- `wlan0` поднят как `<phone-lan-ip>/24`;
- `hostapd` и `dnsmasq` работают, AP включен;
- forwarding и NAT включены;
- firewall разрешает proxy/UI/transparent-порты только с `lo` и hotspot-сети;
- Xray работает, включая SOCKS/HTTP proxy, transparent TCP `12345` и UDP `12346`;
- web UI работает на `http://10.42.23.1:8790` и локально на `http://127.0.0.1:8790`;
- с внешней Wi-Fi сети `<phone-lan-ip>:8790` порт заблокирован;
- статус на экране обновился до `IP <phone-lan-ip> | SSH on | Bat 83% | VPN on`.

После смены пароля старые клиенты должны заново подключиться к `POCOX3-DIRECT` с паролем `<hotspot-passphrase>`. Сразу после перезапуска новых DHCP lease еще не было.

## Как стандартные настройки Ubuntu Touch видят Hotspot

Проверено 2026-05-06.

Стандартная страница Hotspot в Ubuntu Touch находится здесь:

```text
/usr/share/lomiri-system-settings/qml-plugins/hotspot/PageComponent.qml
```

Она не проверяет напрямую `hostapd`, `dnsmasq` или интерфейс `ap0`. Она использует QML-модуль:

```qml
import Lomiri.Connectivity 1.0
```

И смотрит на свойства:

```text
Connectivity.hotspotEnabled
Connectivity.hotspotStored
Connectivity.hotspotSsid
Connectivity.hotspotPassword
Connectivity.hotspotAuth
```

За этим стоит D-Bus сервис:

```text
com.lomiri.connectivity1
/com/lomiri/connectivity1/NetworkingStatus
/com/lomiri/connectivity1/Private
```

Сейчас, когда наша точка доступа реально работает через `hostapd`, стандартный слой видит:

```text
HotspotEnabled = false
HotspotStored = false
ap0 в NetworkManager = unmanaged
```

То есть для стандартных настроек наша точка доступа "невидимая": она поднята вне NetworkManager/Lomiri Connectivity.

Чтобы связать наш функционал со стандартными настройками, есть три пути:

1. Чистый путь: перевести AP на NetworkManager/Lomiri hotspot, а наши VLESS/TPROXY/firewall-скрипты запускать как дополнительный слой при включении hotspot-а.
2. Практичный путь: оставить текущий `hostapd`-роутер и сделать отдельную страницу `POCO X3 Router` в Lomiri System Settings.
3. Грубый путь: патчить стандартную Hotspot-страницу или D-Bus сервис `com.lomiri.connectivity1`, чтобы они читали наш статус и вызывали наши скрипты.

Самый правильный эксперимент на будущее: временно остановить наш `hostapd`, попробовать включить стандартный Hotspot через `com.lomiri.connectivity1`/NetworkManager и проверить, сможет ли он работать на `ap0`, не роняя внешний Wi-Fi на `wlan0`. Если сможет, дальше наши VPN/списки/UI лучше вешать на NetworkManager dispatcher/systemd. Если нет, безопаснее делать отдельную страницу настроек для нашего роутера.

## Тест правильной интеграции через NetworkManager/Lomiri

Дата: 2026-05-06.

Проверили более правильный путь: не поднимать AP через `hostapd` напрямую, а дать NetworkManager поднять hotspot на `ap0`, чтобы стандартные настройки Ubuntu Touch могли увидеть это как обычный Hotspot.

Что выяснилось по исходнику `lomiri-indicator-network`:

- установленная версия: `1.1.1+0~20251221182134.1+ubports24.04.1~1.gbpcd5b2a`;
- код читает AP-интерфейс через Android property `wifi.tethering.interface`;
- при включении hotspot-а стандартный сервис специально отключает обычные Wi-Fi подключения.

Тестовый запуск:

- создан `ap0`;
- задано `setprop wifi.tethering.interface ap0`;
- NetworkManager сделал `ap0` управляемым;
- создано NM-соединение `POCOX3-DIRECT-NM`:
  - SSID `POCOX3-DIRECT`;
  - пароль `<hotspot-passphrase>`;
  - режим `802-11-wireless.mode ap`;
  - `ipv4.method shared`;
  - адрес `10.42.23.1/24`.

Результат:

- NetworkManager успешно поднял hotspot на `ap0`;
- DHCP через NM тоже стартовал;
- но когда стандартный `lomiri-indicator-network` заметил hotspot, он отключил `wlan0` от внешнего Wi-Fi и затем погасил `ap0`;
- SSH по `<phone-lan-ip>` отвалился до срабатывания автоотката.

Автооткат вернул телефон в рабочее состояние. После ручной финальной проверки снова активно:

```text
wlan0: <phone-lan-ip>/24
ap0: 10.42.23.1/24
hostapd: running
dnsmasq: running
Xray/UI/status: active
transparent TCP/UDP: active
```

Вывод: NetworkManager сам по себе умеет поднять AP на `ap0`, но штатный Lomiri Connectivity без патча не подходит для нашего сценария "телефон одновременно подключен к внешнему Wi-Fi и раздает свой hotspot". Для настоящей интеграции со стандартным переключателем нужно патчить `lomiri-indicator-network`, чтобы он не отключал `wlan0`, когда hotspot-интерфейс задан как отдельный `ap0`. Более безопасная альтернатива - отдельная страница `POCO X3 Router` в настройках.

## Стандартный Hotspot теперь связан с нашим роутером

Дата: 2026-05-06.

Сделали патч стандартного сервиса Ubuntu Touch `lomiri-indicator-network`, который стоит за страницей Hotspot в настройках.

Что изменено:

- если hotspot запускается на том же Wi-Fi интерфейсе, что и обычный Wi-Fi, поведение остается штатным;
- если hotspot-интерфейс отдельный `ap0`, а внешний Wi-Fi сидит на `wlan0`, сервис больше не отключает `wlan0`;
- стандартный переключатель Hotspot теперь может включать точку доступа, не роняя внешний Wi-Fi.

Бэкап оригинального бинарника на телефоне:

```text
/usr/libexec/lomiri-indicator-network/lomiri-indicator-network-service.pocox3-before-keep-wlan-20260506
```

Установленный патч:

```text
/usr/libexec/lomiri-indicator-network/lomiri-indicator-network-service
SHA256: 0f6dceca3490838668d38e511a3622d15ea0af4af7681b1a12adfa0c007bf2d4
```

Локальные файлы на компьютере:

```text
D:\projects\pocox3\lomiri-indicator-network-pocox3
D:\projects\pocox3\patches\lomiri-indicator-network-keep-wlan-on-separate-ap.patch
```

Текущее рабочее состояние:

```text
wlan0: <phone-lan-ip>/24, внешний Wi-Fi <upstream-wifi-ssid-2>
ap0: 10.42.0.1/24, стандартный Hotspot POCOX3-DIRECT
HotspotEnabled: true
HotspotStored: true
```

Важно: в режиме стандартного Hotspot адрес точки доступа теперь `10.42.0.1`, а не старый `10.42.23.1`.

Новый адрес web UI со стороны клиента hotspot-а:

```text
http://10.42.0.1:8790
```

Локально с самого телефона UI по-прежнему доступен здесь:

```text
http://127.0.0.1:8790
```

Попытка закрепить старый адрес `10.42.23.1/24` в NetworkManager-профиле не переживает выключение/включение через стандартный Lomiri: сервис возвращает AP к `10.42.0.1/24`. Поэтому наши скрипты теперь автоматически читают фактическую сеть с `ap0`.

## Автозапуск нашего VPN/router слоя поверх стандартного Hotspot

Дата: 2026-05-06.

Добавлен NetworkManager dispatcher:

```text
/etc/NetworkManager/dispatcher.d/90-pocox3-router-extras
```

Он следит за `ap0`:

- когда `ap0` поднимается, запускает наш дополнительный router layer;
- когда `ap0` выключается, снимает правила.

Скрипты на телефоне:

```text
/home/phablet/.local/share/pocox3-router/start-nm-router-extras.sh
/home/phablet/.local/share/pocox3-router/stop-nm-router-extras.sh
/home/phablet/.local/share/pocox3-router/status-nm-router-extras.sh
/home/phablet/.local/share/pocox3-router/test-nm-hotspot-toggle.sh
```

Что делает `start-nm-router-extras.sh`:

- запускает Xray/UI/status сервисы, если они не запущены;
- определяет текущую сеть клиентов по адресу `ap0`;
- открывает protected-порты только для `lo` и клиентов hotspot-а;
- закрывает эти порты со стороны внешней Wi-Fi сети;
- включает transparent TCP `12345`;
- включает UDP TPROXY `12346`;
- включает `pocox3-router-power-block`.

Проверенный firewall в текущем режиме:

```text
allow tcp/10810,10811,12345,8790 from lo
allow tcp/10810,10811,12345,8790 from ap0, 10.42.0.0/24
allow udp/12346 from lo
allow udp/12346 from ap0, 10.42.0.0/24
drop these ports from elsewhere
```

Проверка стандартного переключателя:

- `SetHotspotEnabled false`: `wlan0` остался подключен, `ap0` выключился;
- `SetHotspotEnabled true`: `wlan0` остался подключен, `ap0` снова поднялся;
- dispatcher сам вернул firewall и transparent TCP/UDP правила;
- стандартный слой видит `HotspotEnabled=true`, `HotspotStored=true`.

Проверка безопасности:

- `http://127.0.0.1:8790` с телефона работает;
- `http://<phone-lan-ip>:8790` из внешней Wi-Fi сети не открывается, соединение timeout;
- значит web UI не торчит наружу в upstream-сеть.

## Состояние пакетов после сборки патча

Дата: 2026-05-06.

Для сборки патча на телефоне временно ставились build dependencies. После сборки восстановлены нужные Ubuntu Touch GLES-пакеты:

```text
ubuntu-touch
ubuntu-touch-android9plus
qtubuntu-android
libqt5gui5-gles
libqt5quick5-gles
qtbase5-gles-dev
```

Компилятор и инструменты оставлены:

```text
gcc
g++
cmake
pkg-config
git
```

Проверено:

```text
apt-get check: ok
dpkg --audit: clean
patched lomiri-indicator-network SHA256 unchanged
```

Попытка вернуть `/` в read-only режим командой `mount -o remount,ro /` не прошла: ядро ответило `mount point is busy`. Сейчас `/` остается `rw`. Это зафиксировано, но силой remount не делали, чтобы не рисковать работающим UI.

## Приложение POCO Router

Дата: 2026-05-06.

Создано первое локальное приложение `POCO Router` для Ubuntu Touch.

Иконка:

- выбран вариант 4: черно-желтый POCO-style значок телефона/router-а;
- локальный файл на компьютере:

```text
D:\projects\pocox3\poco-router-app\poco-router.png
```

Файлы приложения на компьютере:

```text
D:\projects\pocox3\poco-router-app\Main.qml
D:\projects\pocox3\poco-router-app\poco-router.desktop
D:\projects\pocox3\poco-router-app\poco-router.png
```

Файлы приложения на телефоне:

```text
/home/phablet/.local/share/poco-router-app/Main.qml
/home/phablet/.local/share/poco-router-app/poco-router.png
/home/phablet/.local/share/applications/poco-router.desktop
```

Приложение видно системе как:

```text
app id: poco-router
name: POCO Router
```

Что умеет первая версия:

- показывает статус из нашего локального status server:

```text
http://127.0.0.1:8765/status
```

- обновляет статус каждые 15 секунд;
- имеет кнопку `Refresh`;
- показывает состояние Hotspot;
- включает/выключает Hotspot через `Lomiri.Connectivity`, то есть через тот же слой, что и стандартные настройки Ubuntu Touch;
- существующий web UI не менялся.

Проверено:

```bash
lomiri-app-launch-appids
lomiri-app-info poco-router
lomiri-app-launch poco-router
```

`lomiri-app-launch` успешно стартовал приложение. Сервис приложения активен:

```text
lomiri-app-launch--application-legacy--poco-router--.service
/usr/lib/qt5/bin/qmlscene /home/phablet/.local/share/poco-router-app/Main.qml
```

Если приложение нужно закрепить на боковой панели Lomiri, его можно найти как `POCO Router` в списке приложений и закрепить обычным способом через интерфейс.

## Отладка приложения POCO Router

Дата: 2026-05-06.

Текущая длинная отладочная заметка сохранена отдельно:

```text
D:\projects\pocox3\POCO_ROUTER_APP_STATE.md
```

Коротко: иконка уже исправлена, но само приложение пока не вышло из экрана загрузки Lomiri. Проверены варианты с локальным `.desktop`, `qmlscene`, `webapp-container`, click-пакетами `pocorouter.pocox3` и коротким `pxrouter.pocox3`. Последний тестовый вариант `pxrouter.pocox3` `0.1.1` был собран как простое Qt Widgets окно, но до скриншота телефон перестал отвечать по SSH на `<phone-lan-ip>`.

Следующий шаг после восстановления связи: проверить или остановить сервис:

```text
lomiri-app-launch--application-click--pxrouter.pocox3_app_0.1.1--.service
```

и снять скриншот через правильный Mir-сокет:

```text
/run/mir_socket
```
## Wi-Fi не поднимался после перезагрузки

Дата: 2026-05-07.

Симптом:

- после перезагрузки телефон не видел Wi-Fi железо;
- `nmcli` показывал `WIFI-HW missing`;
- в `ip -br link` не было `wlan0` и `ap0`;
- Android container был запущен, но modem оставался `OFFLINE`;
- в `dmesg` была ошибка загрузки firmware:

```text
firmware modem.mdt: _request_firmware_load: firmware state wait timeout: rc = -2
subsys-pil-tz 4080000.qcom,mss: modem: Failed to locate modem.mdt(rc:-11)
Timed-out in wlan_hdd_state_ctrl_param_write
```

Проверили гипотезу, что это сломали наши hotspot-изменения:

- временно вернули оригинальный `lomiri-indicator-network-service`;
- временно отключили NetworkManager dispatcher `90-pocox3-router-extras`;
- перезагрузили телефон.

Wi-Fi все равно не появился, поэтому наш hotspot patch и dispatcher не были причиной.

Что оказалось настоящей причиной:

Активным стал host udev rule:

```text
/usr/lib/udev/rules.d/50-firmware.rules
```

Его содержимое:

```text
SUBSYSTEM=="firmware", ACTION=="add", ATTR{loading}="-1"
```

Это правило сразу сообщает ядру, что userspace firmware loading failed. На Ubuntu Touch/Halium firmware для modem должен успевать отдавать Android `ueventd`, а это правило с ним гоняется и сбивает загрузку `modem.mdt`.

Рядом уже был файл:

```text
/usr/lib/udev/rules.d/50-firmware.rules.disabled
```

То есть на этой системе такое правило явно должно оставаться выключенным.

Исправление:

```bash
mv /usr/lib/udev/rules.d/50-firmware.rules /usr/lib/udev/rules.d/50-firmware.rules.pocox3-disabled-20260507
udevadm control --reload-rules
reboot
```

После этого:

- `wlan0` снова появился;
- Wi-Fi подключился к `<upstream-wifi-ssid-1>`;
- `nmcli` показывает `WIFI-HW enabled`, `WIFI enabled`, `CONNECTIVITY full`;
- Lomiri Connectivity показывает `Status='online'`, `WifiEnabled=true`, `ModemAvailable=true`;
- hotspot сохранен, но выключен: `HotspotStored=true`, `HotspotEnabled=false`.

После исправления мы вернули наши hotspot-интеграции:

- patched `lomiri-indicator-network-service` снова активен;
- `/etc/NetworkManager/dispatcher.d/90-pocox3-router-extras` снова активен;
- после еще одной контрольной перезагрузки Wi-Fi все равно нормально поднялся.

Важное на будущее:

Если после `apt upgrade`, переустановки `udev` или других системных пакетов Wi-Fi снова исчезнет с ошибкой `modem.mdt`, первым делом проверить, не появился ли снова активный файл:

```text
/usr/lib/udev/rules.d/50-firmware.rules
```

Если появился, его надо снова отключить/переименовать.

По `apt history` видно, что это почти наверняка случилось во время установки зависимостей для сборки `lomiri-indicator-network` 2026-05-06: вместе с Qt/Lomiri dev-пакетами обновились `udev` и `systemd` с `255.4-1ubuntu8.12` до `255.4-1ubuntu8.15`, и активный firmware stub вернулся.

## Поправка по приложению POCO Router

Дата: 2026-05-07.

Позже выяснилось, что во время тестов приложения Ubuntu Touch/Lomiri был в плохом состоянии: не работало не только наше приложение, но и встроенный браузер и другие приложения. После перезагрузки система ожила, и тестовое приложение `pxrouter.pocox3` с желтым Qt Widgets окном тоже показало желтый фон.

Поэтому старые выводы "этот вариант не работает" по приложению надо считать не окончательными, а сомнительными. Скорее всего, часть вариантов проверялась в момент, когда была сломана сама сессия запуска приложений.

Новый ориентир:

- `pxrouter.pocox3` `0.1.1` с желтым Qt Widgets окном - рабочий видимый baseline после перезагрузки;
- старые варианты с `.desktop`, QML, webapp и click-пакетами не надо выкидывать только из-за старых splash/loading скриншотов;
- перед следующими тестами приложения сначала проверять, что встроенный браузер или системные настройки нормально запускаются;
- если несколько обычных приложений тоже застряли на splash/loading, сначала перезагрузить или восстановить Lomiri-сессию, и только потом оценивать наше приложение.

## Рабочий вариант POCO Router как Ubuntu Touch приложения

Дата: 2026-05-07.

Правильный технический путь для Ubuntu Touch приложения подтвердился:

- `click`-пакет;
- маленький C++ launcher на Qt Quick;
- QML-интерфейс с `Lomiri.Components`;
- web UI на порту `8790` пока оставлен отдельно.

Текущий рабочий пакет:

```text
pocorouter.pocox3 0.2.9
app id: pocorouter.pocox3_app_0.2.9
```

Исходники:

```text
D:\projects\pocox3\poco-router-click
```

Скриншот проверки:

```text
D:\projects\pocox3\screenshots\pocorouter-027.png
```

Что приложение сейчас делает:

- запускается через Lomiri как обычное приложение;
- показывает `POCO Router`;
- читает статус с `http://127.0.0.1:8765/status`;
- отображает IP, SSH, батарею, VPN, RAM и диск;
- имеет кнопку `Refresh`.

Важные выводы:

- `QQmlApplicationEngine` для `MainView` в нашем случае не подошел: QML загружался, но нормальная Mir surface не появлялась.
- Рабочий вариант: `QGuiApplication + QQuickView`.
- `QQuickView::SizeViewToRootObject` с размером root из `Screen.width` / `Screen.height` работает.
- `MainView { Page { ... } }` как корневая структура дал прозрачную surface. `MainView { Rectangle { ... } }` работает.
- Скрипт `poco-router-launcher` должен запускать бинарь через `exec -a "$APP_ID"`, чтобы Lomiri видел правильный `sessionName`.
- После `adb push` с Windows надо делать `chmod 755 poco-router-launcher` перед `click build`, иначе `aa-exec` получает `Permission denied`.
- Черный скриншот через `mirscreencast` не всегда означает, что приложение не рисуется. Иногда просто выключена/нулевая яркость. Перед скриншотом надо включить яркость и display keep-on.

Иконка утверждена и внедрена через SVG. Дизайн: черно-желтая POCO-композиция, темный телефон, желтые hotspot-волны и круг.

```text
D:\projects\pocox3\poco-router-click\poco-router.svg
```

Производный PNG:

```text
D:\projects\pocox3\poco-router-click\poco-router.png
```

Рендер PNG из SVG:

```powershell
.\tools\render-poco-router-icon.ps1
```

В `.desktop` указан `Icon=poco-router.svg`. На телефоне `lomiri-app-info pocorouter.pocox3_app_0.2.9` подтвердил, что Lomiri берет именно SVG из установленного click-пакета.
