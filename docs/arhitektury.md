# Архитектура роутера, Entware и панель

В папку `install` на флешке кладут один архив, без распаковки. Рядом на сервере Entware лежит англоязычный файл с приставкой `EN_`. В `install` кладут файл без этой приставки.

`uname -m` смотрят уже внутри Entware. До установки архитектуру берут из описания модели: Netcraze и Keenetic от Giga 1012 — `aarch64`. Старые модели бывают `mipsel` или `mips`.

Обычная установка этого проекта рассчитана на `aarch64`. Для такого роутера архив Entware скачивают в браузере:

[https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz](https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz)

| `uname -m` | Установщик Entware | Файл панели в выпуске GitHub |
| --- | --- | --- |
| `aarch64`, `arm64` | [aarch64-installer.tar.gz](https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz) | `x-ui-linux-arm64.tar.gz` |
| `armv7l` | ветка `armv7sf-k3.2`, имя архива уточняют перед установкой | `x-ui-linux-armv7.tar.gz` |
| `armv5tel` | ветка `armv5sf-k3.2`, имя архива уточняют перед установкой | `x-ui-linux-armv5.tar.gz` |
| `mipsel` | [mipsel-installer.tar.gz](https://bin.entware.net/mipselsf-k3.4/installer/mipsel-installer.tar.gz) | в выпуске `v3.13.0` файла нет |
| `mips` | [mips-installer.tar.gz](https://bin.entware.net/mipssf-k3.4/installer/mips-installer.tar.gz) | в выпуске `v3.13.0` файла нет |

Выпуск `v3.13.0` публикует ещё `x-ui-linux-armv6.tar.gz`, `x-ui-linux-386.tar.gz`, `x-ui-linux-amd64.tar.gz` и `x-ui-linux-s390x.tar.gz`. Для Netcraze и Keenetic с флешкой Entware из этой таблицы их не берут. На проверенной установке ARM 23 декабря 2026 панель обновлена с `v3.12.0` до `v3.13.0`, файл `x-ui-linux-arm64.tar.gz`.

Когда в выпуске 3X-UI появится архив для MIPS, панель для этих роутеров можно будет ставить тем же проектом. Сейчас на MIPS можно поставить оболочку Entware, а файла панели в выпуске нет.

Пошаговая первичная установка — в разделе «Первичная установка» файла [README.md](https://github.com/Devkvf/Netcraze-Entware-3X-ui-all/blob/cursor/entware-3xui-installer/README.md). Обновление уже стоящей панели — в разделе «Обновление панели» того же файла.
