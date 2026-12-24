#!/bin/sh
# Готовит чистую оболочку Entware к скачиванию скрипта установки панели.
# Ставит только сертификаты и curl. Панель этот скрипт не ставит.
# Файл на GitHub:
#   https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/podgotovka.sh
# Запуск уже внутри Entware, после входа: ssh -p 222 root@192.168.2.1
#   sh /opt/podgotovka.sh
#   sh /opt/tmp/podgotovka.sh

# Entware кладёт свои программы в /opt/bin. Без этого пути opkg может не найтись.
export PATH="/opt/sbin:/opt/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# Остановиться при первой ошибке.
set -e

# Скрипт запускают только внутри Entware.
if [ ! -x /opt/bin/opkg ]; then
    printf '%s\n' "Скрипт запускают в SSH Entware: ssh -p 222 root@192.168.2.1" >&2
    exit 1
fi

printf '%s\n' "Обновляю список пакетов Entware."
opkg update

printf '%s\n' "Ставлю сертификаты и программу curl."
opkg install ca-certificates curl

# Без curl следующий шаг инструкции не скачает установщик панели.
if [ ! -x /opt/bin/curl ]; then
    printf '%s\n' "После установки нет /opt/bin/curl." >&2
    exit 1
fi

# Без сертификатов curl не откроет GitHub по HTTPS.
if [ ! -s /opt/etc/ssl/certs/ca-certificates.crt ]; then
    printf '%s\n' "После установки нет файла сертификатов /opt/etc/ssl/certs/ca-certificates.crt." >&2
    exit 1
fi

printf '%s\n' "Подготовка завершена."
printf '%s\n' "Теперь можно запускать scripts/ustanovit-panel.sh."
