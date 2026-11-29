# Архитектура роутера, Entware и панель

В папку `install` на флешке кладут один архив, без распаковки. Рядом на сервере Entware лежит англоязычный файл с приставкой `EN_`. В `install` кладут файл без этой приставки.

`uname -m` смотрят уже внутри Entware. До установки архитектуру берут из описания модели: Netcraze Ultra NC-1812 и современные Keenetic — `aarch64`. Старые модели Keenetic и Netcraze бывают `mipsel` или `mips`.

| `uname -m` | Установщик Entware | Файл панели в выпуске GitHub |
| --- | --- | --- |
| `aarch64`, `arm64` | [aarch64-installer.tar.gz](https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz) | `x-ui-linux-arm64.tar.gz` |
| `armv7l` | ветка `armv7sf-k3.2`, имя архива уточняем перед скриптом | `x-ui-linux-armv7.tar.gz` |
| `armv5tel` | ветка `armv5sf-k3.2`, имя архива уточняем перед скриптом | `x-ui-linux-armv5.tar.gz` |
| `mipsel` | [mipsel-installer.tar.gz](https://bin.entware.net/mipselsf-k3.4/installer/mipsel-installer.tar.gz) | в выпуске `v3.11.0` файла нет |
| `mips` | [mips-installer.tar.gz](https://bin.entware.net/mipssf-k3.4/installer/mips-installer.tar.gz) | в выпуске `v3.11.0` файла нет |

Выпуск `v3.11.0` публикует ещё `x-ui-linux-armv6.tar.gz`, `x-ui-linux-386.tar.gz`, `x-ui-linux-amd64.tar.gz` и `x-ui-linux-s390x.tar.gz`. Для Netcraze и Keenetic с флешкой Entware из этой таблицы их не берут.

Скрипт `scripts/pokazat-vypusk.sh` каждый раз читает список файлов последнего выпуска. Когда на GitHub появится архив для MIPS, строка этой архитектуры начнёт показывать имя файла.
