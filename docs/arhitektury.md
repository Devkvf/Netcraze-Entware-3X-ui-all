# Архитектура роутера, Entware и панель

В папку `install` на флешке кладут один архив, без распаковки. Рядом на сервере Entware лежит англоязычный файл с приставкой `EN_`. В `install` кладут файл без этой приставки.

`uname -m` смотрят уже внутри Entware. До установки архитектуру берут из описания модели: Netcraze и Keenetic от Giga 1012 — `aarch64`. Старые модели бывают `mipsel` или `mips`.

## Поддерживаемые платформы

Панель этим проектом ставится на ARM: в системе это `aarch64` и `arm64`, файл панели `x-ui-linux-arm64.tar.gz`. Платформа MIPS/MIPSel в поддерживаемые не входит. Панель 3X-UI для `mips` и `mipsel` upstream не выпускается, установка панели на такие роутеры не поддерживается. Скрипты `ustanovit-panel.sh` и `obnovit-panel.sh` сразу останавливаются с ошибкой «Панель 3X-UI для архитектуры … не собиралась.» Оболочку Entware на MIPS поставить можно.

Обычная установка этого проекта рассчитана на ARM (`aarch64`). Для такого роутера архив Entware скачивают в браузере:

[https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz](https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz)

На Mac тот же архив можно скачать командой:

```bash
# Скачать архив Entware для роутера ARM в папку «Загрузки».
curl -fL -o ~/Downloads/aarch64-installer.tar.gz https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz
```

| `uname -m` | Установщик Entware | Файл панели в выпуске GitHub |
| --- | --- | --- |
| `aarch64`, `arm64` | [aarch64-installer.tar.gz](https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz) | `x-ui-linux-arm64.tar.gz` |
| `armv7l` | ветка `armv7sf-k3.2`, имя архива уточняют перед установкой | `x-ui-linux-armv7.tar.gz` |
| `armv6l` | имя архива уточняют перед установкой | `x-ui-linux-armv6.tar.gz` |
| `armv5tel` | ветка `armv5sf-k3.2`, имя архива уточняют перед установкой | `x-ui-linux-armv5.tar.gz` |
| `mipsel` | [mipsel-installer.tar.gz](https://bin.entware.net/mipselsf-k3.4/installer/mipsel-installer.tar.gz) | в выпуске `v3.13.0` файла нет |
| `mips` | [mips-installer.tar.gz](https://bin.entware.net/mipssf-k3.4/installer/mips-installer.tar.gz) | в выпуске `v3.13.0` файла нет |

Выпуск `v3.13.0` публикует ещё `x-ui-linux-386.tar.gz`, `x-ui-linux-amd64.tar.gz` и `x-ui-linux-s390x.tar.gz`. Для Netcraze и Keenetic с флешкой Entware из этой таблицы их не берут. На проверенной установке ARM 23 декабря 2026 панель обновлена с `v3.12.0` до `v3.13.0`, файл `x-ui-linux-arm64.tar.gz`.

Скрипт `scripts/ustanovit-panel.sh` сам читает `uname -m` и выбирает файл панели из этой таблицы. Для ARM (`aarch64`) он берёт `x-ui-linux-arm64.tar.gz`. Для `mips` и `mipsel` файла панели нет: скрипты `ustanovit-panel.sh` и `obnovit-panel.sh` сразу останавливаются и пишут «Панель 3X-UI для архитектуры … не собиралась.» Платформа MIPS/MIPSel не поддерживается. Оболочку Entware на таком роутере поставить можно.

Когда в выпуске 3X-UI появится архив для MIPS, панель для этих роутеров можно будет ставить тем же проектом.

## Как архитектура связана с установкой

Сначала ставят оболочку Entware архивом из таблицы выше. Нажатия у роутера — в [docs/01-operator-router-i-fleshka.md](https://github.com/Devkvf/Netcraze-Entware-3X-ui-all/blob/cursor/entware-3xui-installer/docs/01-operator-router-i-fleshka.md).

Затем первичная установка панели идёт двумя шагами внутри Entware.

Шаг 1. Подготовка. На чистой Entware `curl` ещё нет, поэтому скрипт сначала скачивают на компьютер:

```bash
# Скачать с GitHub скрипт подготовки Entware.
curl -fL -o ~/Downloads/podgotovka.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/67f5f8e/scripts/podgotovka.sh
```

```bash
# Скопировать скрипт подготовки на флешку роутера. Порт Entware — 222.
scp -P 222 ~/Downloads/podgotovka.sh root@192.168.2.1:/opt/podgotovka.sh
```

На роутере, после `ssh -p 222 root@192.168.2.1`:

```bash
# Шаг 1. Подготовить Entware: opkg update, сертификаты и curl.
sh /opt/podgotovka.sh
```

Шаг 2. Установка панели. Скрипт сам выбирает файл выпуска по архитектуре:

```bash
# Создать временную папку на флешке, если её ещё нет.
mkdir -p /opt/tmp
```

```bash
# Скачать с GitHub скрипт установки панели.
curl -fsSL -o /opt/tmp/ustanovit-panel.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/67f5f8e/scripts/ustanovit-panel.sh
```

```bash
# Разрешить запуск скачанного файла.
chmod 755 /opt/tmp/ustanovit-panel.sh
```

```bash
# Шаг 2. Поставить панель. Скрипт сам возьмёт последний выпуск 3X-UI.
sh /opt/tmp/ustanovit-panel.sh
```

Обновление уже стоящей панели — отдельный блок. Скрипт снова выбирает файл выпуска по архитектуре:

```bash
# Скачать с GitHub свежий скрипт обновления панели.
curl -fsSL -o /opt/etc/x-ui/obnovit.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/67f5f8e/scripts/obnovit-panel.sh
```

```bash
# Разрешить запуск скачанного файла.
chmod 755 /opt/etc/x-ui/obnovit.sh
```

```bash
# Обновить панель до последнего стабильного выпуска с GitHub.
sh /opt/etc/x-ui/obnovit.sh
```

Пошаговая инструкция целиком — в [README.md](https://github.com/Devkvf/Netcraze-Entware-3X-ui-all/blob/cursor/entware-3xui-installer/README.md).
