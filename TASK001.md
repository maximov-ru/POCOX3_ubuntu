хочу сделать следующее: програмку, или использовать уже готовые,
чтобы можно было:

* Подключаться к VPN по vless протоколу
* раздавать точку доступа так, 
чтобы трафик был настраиваемым как пойдет соединение через vpn или напрямую(эта часть может скрыта в vpn клиенте)
* ну и чтобы одновременно и самой быть подключенной к wifi

## Разбор 2026-05-05

Идея похожа на маленький travel-router:

1. Телефон сам подключен к внешнему Wi-Fi как клиент.
2. Телефон поднимает свою точку доступа.
3. Клиенты этой точки получают DHCP/DNS от телефона.
4. Дальше трафик клиентов идет либо напрямую через внешний Wi-Fi, либо через VLESS/VPN-прокси.

Что уже проверено на POCO X3 NFC с Ubuntu Touch:

- `iw dev` показывает `wlan0` в режиме `managed`, подключенный к `<upstream-wifi-ssid-1>`.
- `iw list` показывает поддержку одновременных комбинаций `managed + AP`, то есть Wi-Fi-клиент + точка доступа на одном чипе теоретически возможны.
- NetworkManager есть: версия `1.46.0`, UBports-сборка.
- `dnsmasq-base` установлен, команда `dnsmasq` доступна.
- `hostapd` не установлен, но доступен в apt: `2:2.10-21ubuntu0.4`.
- `iptables` доступен, backend `legacy`.
- `nftables`/`nft` пока не установлен.
- IPv4 forwarding сейчас выключен: `net.ipv4.ip_forward = 0`.
- `xray` уже работает как user-service и слушает локальные inbounds:
  - SOCKS: `127.0.0.1:10808`
  - HTTP: `127.0.0.1:10809`
  - outbound: VLESS Reality.

Важная мысль: VLESS сам по себе не IP-VPN, а прокси-протокол. Чтобы через него ходили обычные программы клиентов hotspot-а, нужен один из слоев превращения обычного IP-трафика в proxy-трафик:

- ручная настройка SOCKS/HTTP proxy на клиентах;
- transparent proxy через `iptables`/TPROXY + Xray;
- TUN/TProxy-решение через `sing-box`;
- отдельные правила policy routing/NAT для режимов direct/vpn/split.

Возможные инструменты:

- `NetworkManager`/`nmcli`: самый быстрый путь для AP с `ipv4.method shared`, но надо осторожно тестировать, чтобы не оборвать текущий Wi-Fi/SSH.
- `hostapd` + `dnsmasq`: более контролируемый AP/DHCP вариант, особенно если делать отдельный виртуальный интерфейс `ap0`.
- `iptables` + `ip rule` + `ip route`: NAT, маркировка пакетов, direct/vpn/split режимы.
- `xray`: уже установлен и умеет наш VLESS Reality; для прозрачного режима можно добавить inbound `dokodemo-door`/`tunnel` с `followRedirect`.
- `sing-box`: альтернативный клиент, удобен для VLESS + TUN/TProxy + routing rules; возможно лучший вариант для аккуратного "почти весь трафик через VPN".
- `systemd`: сервисы для AP, DHCP, firewall/routing, VPN, переключения режимов.
- `powerd-cli`/repowerd: когда hotspot активен, телефон нельзя отправлять в deep sleep, иначе раздача и VPN-сессии будут рваться.

Предлагаемый порядок экспериментов:

1. Без VPN поднять hotspot и NAT direct: доказать, что `wlan0` как Wi-Fi uplink и AP одновременно реально работают на этом ядре/драйвере.
2. Добавить простой proxy-режим: клиенты вручную используют `10.x.x.1:10808` или `10.x.x.1:10809`.
3. Добавить transparent TCP через Xray + iptables.
4. Отдельно решить UDP/DNS/QUIC: либо проксировать через TProxy/sing-box, либо блокировать UDP/443, либо маршрутизировать DNS через телефон.
5. Сделать режимы:
   - `direct`: только NAT;
   - `vpn`: весь hotspot через VLESS;
   - `split`: часть клиентов или доменов через VLESS, остальное напрямую.

Главные риски:

- Тест AP может временно оборвать Wi-Fi SSH, поэтому первый эксперимент лучше делать с запасным доступом: экран телефона, USB/ADB/SSH или готовая команда отката.
- Одновременный STA+AP зависит от драйвера, канала и диапазона. `iw list` выглядит хорошо, но реальный запуск `hostapd` надо проверять.
- Transparent UDP сложнее TCP. Для браузеров придется отдельно думать про DNS и QUIC (`udp/443`).
- В режиме hotspot/router нужно блокировать suspend/deep sleep.

## Эксперимент 1: direct hotspot без VPN

Дата: 2026-05-05.

Сделано:

- Установлен `hostapd`.
- Подготовлены скрипты на ПК в `D:\projects\pocox3\router-lab`.
- Те же скрипты скопированы на телефон в `/home/phablet/.local/share/pocox3-router`.
- Проверено, что драйвер позволяет создать отдельный AP-интерфейс `ap0` рядом с текущим `wlan0`.
- Запущен direct hotspot:
  - SSID: `POCOX3-DIRECT`
  - WPA2 passphrase: `<hotspot-passphrase>`
  - AP address: `10.42.23.1/24`
  - DHCP range: `10.42.23.10` - `10.42.23.100`
  - uplink: `wlan0`
  - NAT: `10.42.23.0/24` -> `wlan0`
- `net.ipv4.ip_forward` включен.
- Созданы отдельные iptables-цепочки `POCOX3_FWD` и `POCOX3_NAT`.
- `hostapd` активен, `dnsmasq` активен.
- `wlan0` и SSH после запуска не отвалились.
- Сам телефон после запуска hotspot-а пингует внешний адрес через текущий Wi-Fi.
- Включен временный suspend-blocker через `powerd-cli active`, чтобы телефон не ушел в deep sleep во время router-теста.

Итоговое подтверждение:

- AP поднят и `hostapd_cli -i ap0 status` показывает `state=ENABLED`, `ssid=POCOX3-DIRECT`, `channel=6`, `freq=2437`.
- Клиент подключился и получил DHCP lease `10.42.23.85`, hostname `<test-client-hostname>`.
- `hostapd_cli -i ap0 all_sta` показывает клиента как `[AUTH][ASSOC][AUTHORIZED]`.
- Интернет у клиента работает.
- Счетчики `iptables` подтвердили реальный forward/NAT:
  - `ap0 -> wlan0`: пакеты/байты растут.
  - `wlan0 -> ap0`: ответный трафик растет.
  - `POCOX3_NAT MASQUERADE`: счетчики растут.
- Значит первый слой "Wi-Fi uplink + hotspot + direct NAT" выполнен.

Команды:

```bash
sudo /home/phablet/.local/share/pocox3-router/status-direct.sh
sudo /home/phablet/.local/share/pocox3-router/stop-direct.sh
sudo /home/phablet/.local/share/pocox3-router/start-direct.sh
sudo /home/phablet/.local/share/pocox3-router/confirm-direct.sh
```

Проверка клиентов:

```bash
sudo /home/phablet/.local/share/pocox3-router/status-direct.sh
```

В статусе должны быть DHCP lease и station в `hostapd stations`.

## Эксперимент 2: ручной proxy через VLESS

Дата: 2026-05-05.

Сделано:

- В Xray добавлены отдельные inbounds для клиентов hotspot-а:
  - SOCKS: `10.42.23.1:10810`
  - HTTP: `10.42.23.1:10811`
- Технически Xray слушает `0.0.0.0:10810` и `0.0.0.0:10811`, но доступ ограничен firewall-ом.
- В `iptables` добавлена цепочка `POCOX3_INPUT`:
  - разрешает `tcp/10810,10811` только с `ap0` и `10.42.23.0/24`;
  - режет доступ к этим портам с остальных интерфейсов.
- Проверка с ПК на `<phone-lan-ip-old>:10811` дала timeout, то есть со стороны внешней Wi-Fi-сети proxy не открыт.
- Локальный старый Xray HTTP proxy `127.0.0.1:10809` успешно отдал внешний IP VLESS-сервера, значит outbound VLESS работает.
- Backup Xray config на телефоне:

```text
/home/phablet/.config/xray/config.json.pocox3-before-ap-proxy-20260505-214412
```

Как проверить с клиента, подключенного к `POCOX3-DIRECT`:

- HTTP proxy:
  - host: `10.42.23.1`
  - port: `10811`
- SOCKS5 proxy:
  - host: `10.42.23.1`
  - port: `10810`
  - auth: none

Ожидаемый результат: при открытии `https://api.ipify.org` или похожего сервиса внешний IP должен быть IP VLESS-сервера, а не IP домашнего провайдера.

Итоговое подтверждение:

- На Google Pixel 8, подключенном к `POCOX3-DIRECT`, в настройках Wi-Fi сети включен ручной HTTP proxy:
  - hostname: `10.42.23.1`
  - port: `10811`
- Пользователь подтвердил, что proxy-режим заработал.
- Значит второй слой работает: клиенты hotspot-а могут ходить через VLESS при ручной настройке proxy.

Следующая возможная фаза: transparent proxy, чтобы клиентам не надо было вручную прописывать HTTP/SOCKS proxy.

## Эксперимент 3: transparent TCP через VLESS

Дата: 2026-05-05.

Сделано:

- В Xray добавлен inbound:
  - tag: `transparent-tcp-ap`
  - protocol: `dokodemo-door`
  - listen: `0.0.0.0`
  - port: `12345`
  - `followRedirect: true`
  - network: `tcp`
- Xray config backup:

```text
/home/phablet/.config/xray/config.json.pocox3-before-transparent-tcp-20260505-215623
```

- Добавлены скрипты:

```bash
sudo /home/phablet/.local/share/pocox3-router/start-transparent-tcp.sh
sudo /home/phablet/.local/share/pocox3-router/stop-transparent-tcp.sh
sudo /home/phablet/.local/share/pocox3-router/status-transparent-tcp.sh
sudo /home/phablet/.local/share/pocox3-router/start-block-quic.sh
sudo /home/phablet/.local/share/pocox3-router/stop-block-quic.sh
```

- Включена NAT chain `POCOX3_TPROXY_TCP`:
  - `PREROUTING -i ap0 -s 10.42.23.0/24 -p tcp -> POCOX3_TPROXY_TCP`
  - локальные/private/multicast destination ranges исключены через `RETURN`;
  - остальной TCP редиректится на Xray `--to-ports 12345`.
- Порт `12345` закрыт от внешней Wi-Fi-сети через `POCOX3_INPUT`; доступ разрешен только с `ap0` / `10.42.23.0/24`.
- Включена блокировка `udp/443` для клиентов `ap0`, чтобы Chrome/Android не обходил TCP через QUIC/HTTP3.
- Счетчики `POCOX3_TPROXY_TCP` начали расти, значит TCP-трафик клиентов попадает в redirect.

Итоговое подтверждение:

- На Pixel 8 в настройках сети `POCOX3-DIRECT` ручной proxy отключен: `Proxy -> None`.
- `https://api.ipify.org` без ручного proxy показывает `<vpn-external-ip>`.
- Значит transparent TCP через Xray/VLESS работает для обычного TCP web-трафика.
- Счетчики `POCOX3_TPROXY_TCP` растут, `POCOX3_INPUT` защищает порты `10810,10811,12345` от внешней Wi-Fi-сети.

Ограничение текущей версии: это transparent TCP, не полноценный TUN/TProxy для всего UDP. DNS сейчас обслуживает `dnsmasq` напрямую, UDP кроме `udp/443` продолжает идти через direct NAT.

## Эксперимент 4: списки direct/vpn

Дата: 2026-05-05.

Добавлена файловая модель split routing для Xray.

Файлы на телефоне:

```text
/home/phablet/.local/share/pocox3-router/rules/default-policy.txt
/home/phablet/.local/share/pocox3-router/rules/direct-domains.txt
/home/phablet/.local/share/pocox3-router/rules/vpn-domains.txt
/home/phablet/.local/share/pocox3-router/rules/direct-ips.txt
/home/phablet/.local/share/pocox3-router/rules/vpn-ips.txt
```

Скрипты:

```bash
/home/phablet/.local/share/pocox3-router/apply-routing-rules.sh
/home/phablet/.local/share/pocox3-router/status-routing-rules.sh
```

Текущая политика:

- `default-policy.txt`: `vpn`
- private IP ranges: always `direct`
- `direct-domains.txt`: содержит canary `domain:ifconfig.me`
- всё остальное по умолчанию идет через `vless-reality-out`

Проверка:

- До правила `ifconfig.me` через Xray proxy показывал VPN IP `<vpn-external-ip>`.
- После добавления `domain:ifconfig.me` в `direct-domains.txt`, запрос через тот же Xray proxy показывает direct-uplink IP `<direct-uplink-ip>`.
- `api.ipify.org` при этом продолжает показывать VPN IP `<vpn-external-ip>`.
- Значит split routing по доменным спискам работает.

Синтаксис доменов:

```text
domain:example.com
full:example.com
keyword:google
regexp:^.+\.example\.com$
geosite:private
*.example.org
example.net
```

Синтаксис IP:

```text
1.1.1.1
8.8.8.0/24
geoip:private
```

После изменения любого файла правил:

```bash
/home/phablet/.local/share/pocox3-router/apply-routing-rules.sh
```

## Эксперимент 5: UDP через TPROXY

Дата: 2026-05-05.

Проверено, что ядро принимает iptables TPROXY rules для TCP и UDP.

Добавлен Xray inbound:

```text
tag: transparent-udp-ap
protocol: dokodemo-door
listen: 0.0.0.0
port: 12346
network: udp
followRedirect: true
```

Скрипты:

```bash
sudo /home/phablet/.local/share/pocox3-router/start-transparent-udp.sh
sudo /home/phablet/.local/share/pocox3-router/stop-transparent-udp.sh
sudo /home/phablet/.local/share/pocox3-router/status-transparent-udp.sh
```

Включено:

- `ip rule` для `fwmark 0x1/0x1` -> table `100`
- `ip route` table `100`: `local default dev lo`
- mangle chain `POCOX3_TPROXY_UDP`
- UDP от клиентов `ap0` редиректится TPROXY на Xray `12346`
- private/local/multicast ranges исключены
- порт `udp/12346` закрыт от внешней Wi-Fi-сети через `POCOX3_INPUT`
- старая блокировка `udp/443` снята

Текущий статус:

- UDP TPROXY включен.
- Счетчики пока нулевые, потому что текущая проверка Pixel почти не генерировала внешнего UDP; DNS к роутеру `10.42.23.1` специально исключен и обслуживается `dnsmasq`.
- Нужно отдельно подтвердить на UDP-трафике, например WebRTC/STUN или приложением, которое точно ходит UDP наружу.

Ограничение DNS: DNS клиентов на `10.42.23.1:53` обслуживает `dnsmasq`, а upstream DNS-запросы самого `dnsmasq` пока идут напрямую, потому что это local OUTPUT телефона, не `PREROUTING` трафик клиента. Для DNS-over-VPN нужен отдельный слой: Xray DNS inbound/outbound, DoH proxy, или переход на sing-box/TUN.

## Эксперимент 6: web UI для списков

Дата: 2026-05-05.

Сделан маленький HTTP UI на C для редактирования split-routing списков.

Локальные файлы на ПК:

```text
D:\projects\pocox3\router-lab\pocox3-router-ui.c
D:\projects\pocox3\router-lab\pocox3-router-ui.service
```

Файлы на телефоне:

```text
/home/phablet/.local/share/pocox3-router/pocox3-router-ui.c
/home/phablet/.local/bin/pocox3-router-ui
/home/phablet/.config/systemd/user/pocox3-router-ui.service
```

URL:

```text
http://10.42.23.1:8790
http://127.0.0.1:8790
```

Авторизация:

```text
username: admin
password: <router-ui-password>
```

Сначала использовался HTTP Basic Auth, но встроенный браузер Ubuntu Touch плохо обрабатывает системное модальное окно логина. 2026-05-05 вход переделан на обычную HTML-форму:

- `/login` показывает HTML-форму username/password;
- после успешного входа ставится cookie `pocox3_router_session`;
- `/logout` очищает cookie;
- Basic Auth header всё ещё поддерживается как технический fallback, если клиент присылает его явно.

Что умеет UI:

- редактировать `default-policy.txt`;
- редактировать `direct-domains.txt`;
- редактировать `vpn-domains.txt`;
- редактировать `direct-ips.txt`;
- редактировать `vpn-ips.txt`;
- `Save only`: сохранить файлы и сделать backup;
- `Save & Apply`: сохранить, сделать backup, запустить `apply-routing-rules.sh`, показать вывод;
- показывать вывод `status-routing-rules.sh`.

Проверено:

- сервис `pocox3-router-ui.service` active;
- без авторизации сервер показывает обычную HTML login form;
- с `admin / <router-ui-password>` открываются `/` и `/status`;
- POST `/login` устанавливает cookie-сессию;
- POST `Save only` создает backup в `/home/phablet/.local/share/pocox3-router/rules/backups`;
- POST `Save & Apply` возвращает `Configuration OK`, Xray остается active;
- с внешней Wi-Fi сети `<phone-lan-ip-old>:8790` timeout/blocked;
- firewall разрешает `tcp/8790` только с `lo` и `ap0`/`10.42.23.0/24`.

## Обновление 2026-05-06: новый upstream IP и пароль AP

Телефон переехал в другую внешнюю Wi-Fi сеть. Новый адрес для SSH и диагностики:

```text
wlan0: <phone-lan-ip>/24
```

Текущие параметры hotspot-а:

```text
SSID: POCOX3-DIRECT
WPA2 passphrase: <hotspot-passphrase>
AP address: 10.42.23.1/24
DHCP range: 10.42.23.10 - 10.42.23.100
```

Сделан backup старого `hostapd.conf`:

```text
/home/phablet/.local/share/pocox3-router/hostapd.conf.pocox3-before-passphrase-20260506
```

Router stack после смены пароля поднят заново и проверен:

- `hostapd` и `dnsmasq` работают;
- `ap0` поднят, `wlan0` остается подключенным к внешней сети;
- forwarding, NAT и `POCOX3_INPUT` firewall активны;
- manual proxy-порты `10810/10811`, transparent TCP `12345`, UDP TPROXY `12346` и UI `8790` доступны только с hotspot-сети/localhost;
- Xray, router UI и status-сервисы active;
- UI локально отвечает, а доступ с внешней Wi-Fi сети на `<phone-lan-ip>:8790` заблокирован;
- новых DHCP lease сразу после смены пароля нет, клиентам нужно переподключиться с новым паролем.

## Связь со стандартными настройками Ubuntu Touch

Проверено 2026-05-06.

Стандартные настройки Hotspot используют не `hostapd` напрямую, а QML API `Lomiri.Connectivity 1.0`, который ходит в D-Bus сервис `com.lomiri.connectivity1`. Этот сервис, судя по интерфейсам и строкам бинарника, управляет hotspot-ом через NetworkManager.

Текущее состояние:

- наш AP работает через `hostapd`/`dnsmasq`/`iptables`;
- `nmcli` показывает `ap0:wifi:unmanaged`;
- `com.lomiri.connectivity1.NetworkingStatus.HotspotEnabled = false`;
- `HotspotStored = false`.

Вывод: стандартный переключатель Hotspot не знает о нашей точке доступа.

Варианты интеграции:

- Перевести точку доступа под NetworkManager и использовать стандартный Hotspot как источник правды. Наши VLESS/TPROXY/firewall/rules запускать через dispatcher/systemd после включения NM hotspot-а.
- Оставить текущий надежный `hostapd`-стек и добавить отдельную страницу в Lomiri System Settings для `POCO X3 Router`.
- Патчить стандартную Hotspot-страницу или `com.lomiri.connectivity1`, чтобы она управляла нашими скриптами. Это более хрупко и сильнее привязано к версии Ubuntu Touch.

Перед миграцией на NetworkManager нужно отдельно проверить, умеет ли стандартный hotspot на этом телефоне поднимать AP на `ap0`, не отключая `wlan0` от внешнего Wi-Fi.

## Эксперимент 7: NetworkManager hotspot на ap0

Дата: 2026-05-06.

Цель: проверить "правильный" путь, где точку доступа поднимает NetworkManager, а стандартный Lomiri Hotspot потенциально видит ее как свою.

Сделаны тестовые скрипты:

```text
D:\projects\pocox3\router-lab\start-nm-hotspot-test.sh
D:\projects\pocox3\router-lab\rollback-nm-hotspot-test.sh
```

Копии на телефоне:

```text
/home/phablet/.local/share/pocox3-router/start-nm-hotspot-test.sh
/home/phablet/.local/share/pocox3-router/rollback-nm-hotspot-test.sh
```

Перед тестом был поставлен автооткат через systemd timer на 300 секунд.

Что сработало:

- `ap0` был создан как `__ap`;
- `setprop wifi.tethering.interface ap0` сработал как подсказка для Lomiri;
- NetworkManager успешно активировал AP-соединение `POCOX3-DIRECT-NM`;
- AP получил `10.42.23.1/24`;
- NM shared-mode `dnsmasq` стартовал и выдал DHCP-диапазон `10.42.23.10 -- 10.42.23.254`.

Что сломалось:

- после рестарта/активации стандартного `lomiri-indicator-network` сервис выставил `disconnectWifi=true`;
- NetworkManager по запросу процесса пользователя `phablet` отключил `wlan0` от `<upstream-wifi-ssid-2>`;
- затем был деактивирован и `ap0`;
- SSH отвалился до автоотката.

Итог: чистый NetworkManager AP на `ap0` технически возможен, но штатный Lomiri Hotspot без изменения поведения не подходит для одновременного `wlan0` upstream + `ap0` hotspot. Следующий правильный шаг, если хотим именно стандартный переключатель, - патчить `lomiri-indicator-network`, чтобы при `wifi.tethering.interface=ap0` он не деактивировал `wlan0`. Если не хотим лезть в системный сервис, лучше делать отдельный settings-плагин для нашего роутера.
