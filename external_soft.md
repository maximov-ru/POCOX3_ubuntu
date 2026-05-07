# external_soft

`external_soft/` - локальная папка для сторонних бинарников, прошивок, установщиков, драйверов и скачанных релизных архивов, которые использовались в экспериментах с POCO X3 NFC.

Эта папка специально добавлена в `.gitignore`. Ее не нужно тащить в будущий GitHub-репозиторий: она большая, часть файлов может иметь неясные условия распространения, а большинство можно скачать заново из первоисточников.

Текущий локальный размер после уборки: примерно `15.7 GB`.

## Структура

```text
external_soft/
  firmware/
  installers/
  recoveries/
  upstream_sources/
  windows_android_tools/
  xray/
```

## firmware/

Размер: примерно `14.8 GB`.

Что лежит внутри:

- `android10-base/`
  - Распакованная Xiaomi Android 10 fastboot-прошивка, которая использовалась как обязательная Halium 10 база перед установкой Ubuntu Touch.
  - Внутри есть fastboot-скрипты прошивки и образы разделов.
  - Важно: не использовать `flash_all_lock.bat`, он блокирует загрузчик обратно.
- `surya_global_images_V12.0.9.0.QJGMIXM_20210508.0000.00_10.0_global_1b411d7477.tgz`
  - Xiaomi Global Android 10 fastboot ROM для POCO X3 NFC `surya`.
  - Эта прошивка успешно использовалась перед установкой Ubuntu Touch.
  - Ожидаемый MD5 из ранних заметок: `1b411d7477e2f1e3c45ae20037ba8808`.
- `miui_SURYAGlobal_V12.0.9.0.QJGMIXM_7f83537667_10.0.zip`
  - Xiaomi Global Android 10 recovery ROM.
  - Был скачан во время подготовки к Ubuntu Touch.
- `surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz`
  - Частично скачанный Xiaomi Global Android 12 fastboot ROM для исходной стоковой прошивки.
  - Сейчас локально около `46 MB`, а полный ожидаемый размер около `4.75 GB`.
  - Нужен только если будем восстанавливать сток или докачивать исходную прошивку.
- `stock-rom-links.txt`
  - Сохраненные ссылки и заметки по исходной стоковой прошивке.

Известные ссылки из проектных заметок:

```text
https://bigota.d.miui.com/V12.0.9.0.QJGMIXM/surya_global_images_V12.0.9.0.QJGMIXM_20210508.0000.00_10.0_global_1b411d7477.tgz
https://bigota.d.miui.com/V12.0.9.0.QJGMIXM/miui_SURYAGlobal_V12.0.9.0.QJGMIXM_7f83537667_10.0.zip
https://bigota.d.miui.com/V14.0.2.0.SJGMIXM/surya_global_images_V14.0.2.0.SJGMIXM_20230612.0000.00_12.0_global_5c97f3fb79.tgz
```

## recoveries/

Размер: примерно `128 MB`.

Что лежит внутри:

- `twrp-3.7.1_12-1-surya-19.06.img`
  - Recovery-образ, который временно загружался для root-доступа в recovery и дампа критичных разделов.
  - Использовался через `fastboot boot`, постоянно в телефон не прошивался.
  - SHA256 из ранних заметок: `978C70A7317BC55A204FDA48130C4BF5A958BEA36F83211416F9FA1FFBF31ABE`.

Известная ссылка:

```text
https://sourceforge.net/projects/surya-aosp/files/Recovery/twrp-3.7.1_12-1-surya-19.06.img/download
```

## installers/

Размер: примерно `86.8 MB`.

Что лежит внутри:

- `ubports-installer_0.11.2_win_x64.exe`
  - UBports Installer для Windows.
  - Использовался для установки Ubuntu Touch после прошивки Android 10 базы.
  - SHA256 из ранних заметок: `E8CB3B8835A88CAD08EEBB3BD567F97D16CBEFC4BF1AC5CFB2123905CEA4B225`.
- `ubports-installer_0.11.2_win_x64.exe.sha256`
  - Локальный checksum-файл рядом с установщиком.

Главная страница:

```text
https://ubports.com/ubports-installer
```

## windows_android_tools/

Размер: примерно `683 MB`.

Что лежит внутри:

- `adbinstaller/`
  - Небольшой helper для установки ADB.
- `adbinstaller.zip`
  - Архивная копия ADB installer helper.
- `Driver Xiaomi Fastboot/`
  - Пакет Xiaomi/Android fastboot USB-драйверов для Windows.
- `fastboot_r29.0.6-windows/`
  - Windows ADB/Fastboot tools, которые использовались в начале проекта.
- `miflash_unlock_en_7.6.727.43/`
  - Xiaomi Mi Unlock tool.
- `miflash_unlock_en_7.6.727.43.zip`
  - Архивная копия Mi Unlock tool.
- `Необходимые файлы XIAOMI.zip`
  - Разный локальный Xiaomi helper package.
- `Установка.txt`
  - Маленькая инструкция, которая шла рядом с Xiaomi helper-файлами.

Текущие предпочтительные platform-tools на этом ПК раньше находились здесь:

```text
C:\Program Files\platform-tools\adb.exe
C:\Program Files\platform-tools\fastboot.exe
```

Поэтому `windows_android_tools/` сейчас скорее аварийный/архивный набор.

## upstream_sources/

Размер: примерно `5.4 MB`.

Что лежит внутри:

- `lomiri-indicator-network-pocox3/`
  - Локальный upstream-клон `lomiri-indicator-network`, который использовался для анализа и патча стандартного Hotspot поведения Ubuntu Touch.
  - Внутри сохранен вложенный `.git`, поэтому эту папку нельзя оставлять в корне будущего репозитория: Git будет воспринимать ее как embedded repository/submodule.
  - Нужное изменение сохранено отдельно в tracked-папке проекта:

```text
patches/lomiri-indicator-network-keep-wlan-on-separate-ap.patch
```

Если понадобится заново собрать или проверить патч, можно использовать этот локальный клон как удобную рабочую копию, но в GitHub-репозиторий должен идти именно patch-файл, а не весь upstream-клон.

## xray/

Размер: примерно `18.8 MB`.

Что лежит внутри:

- `Xray-linux-arm64-v8a.zip`
  - Официальный архив Xray-core для Linux arm64, использованный для VLESS/Reality клиента на Ubuntu Touch.
  - Использованная версия: `v26.3.27`.
  - SHA256 из ранних заметок: `4D30283AE614E3057F730F67CD088A42BE6FDF91F8639D82CB69E48CDE80413C`.
- `Xray-linux-arm64-v8a.zip.dgst`
  - Официальный digest-файл, сохраненный рядом с архивом.

Известная ссылка:

```text
https://github.com/XTLS/Xray-core/releases/download/v26.3.27/Xray-linux-arm64-v8a.zip
```

## Что важно для будущего репозитория

- В репозитории стоит хранить исходники, QML, C helpers, скрипты, патчи и Markdown-заметки.
- `external_soft/` остается локальной и игнорируется Git.
- `backups/` тоже игнорируется: там локальные бэкапы телефона и дампы разделов.
- `screenshots/` тоже игнорируется, если только мы не перенесем небольшие отобранные картинки в отдельную tracked-папку для документации.
- Старые заметки могут ссылаться на прежние пути вроде `firmware/`, `recoveries/` или `installers/` в корне проекта. После этой уборки эти файлы лежат внутри `external_soft/`.
- Старый рабочий клон `lomiri-indicator-network-pocox3/` теперь лежит в `external_soft/upstream_sources/`; в репозитории остается только patch-файл.
