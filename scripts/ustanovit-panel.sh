#!/bin/sh
# Ставит последний выпуск 3X-UI в Entware на флешке.
# Файл на GitHub:
#   https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/f705243/scripts/ustanovit-panel.sh
# Запуск уже внутри Entware, после входа: ssh -p 222 root@192.168.2.1
# Логин root, пароль keenetic.
#   curl -fsSL -o /opt/tmp/ustanovit-panel.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/f705243/scripts/ustanovit-panel.sh
#   chmod 755 /opt/tmp/ustanovit-panel.sh
#   sh /opt/tmp/ustanovit-panel.sh
#   sh /opt/tmp/ustanovit-panel.sh v3.13.0
# Для первой установки сначала запускают scripts/podgotovka.sh, затем этот скрипт.
# Скрипт обновления скачивают позже, когда панель уже стоит.
# Если последний выпуск не встаёт, скрипт печатает список выпусков
# и спрашивает, какой поставить.
# На чистой оболочке bash ещё нет: скрипт ставит его и продолжает им.

export PATH="/opt/sbin:/opt/bin:/usr/sbin:/usr/bin:/sbin:/bin"
if [ ! -x /opt/bin/opkg ]; then
    printf '%s\n' "Скрипт запускают в SSH Entware: ssh -p 222 root@192.168.2.1" >&2
    exit 1
fi
case "$(uname -m)" in
    mips | mipsel)
        printf '%s\n' "Панель 3X-UI для архитектуры $(uname -m) не собиралась." >&2
        printf '%s\n' "В выпусках 3X-UI нет файла панели для MIPS. Entware на этом роутере поставить можно, панель этим проектом не ставится." >&2
        exit 1
        ;;
esac
if [ ! -x /opt/bin/bash ]; then
    printf '%s\n' "Ставлю bash" >&2
    opkg update || exit 1
    opkg install bash || exit 1
fi
if [ ! -x /opt/bin/bash ]; then
    printf '%s\n' "Пакет bash не дал /opt/bin/bash" >&2
    exit 1
fi
if [ -z "${INSTALL_PANEL_BASH_REEXEC:-}" ]; then
    INSTALL_PANEL_BASH_REEXEC=1
    export INSTALL_PANEL_BASH_REEXEC
    exec /opt/bin/bash "$0" "$@"
    printf '%s\n' "Не удалось запустить /opt/bin/bash" >&2
    exit 1
fi

set -u
set -o pipefail

PANEL_DIR="/opt/etc/x-ui"
BIN="${PANEL_DIR}/xui"
DB="${PANEL_DIR}/db/x-ui.db"
CERT="${PANEL_DIR}/cert/webCert.pem"
KEY="${PANEL_DIR}/cert/webCertKey.pem"
LOG_DIR="/opt/var/log/x-ui"
WRAPPER="${PANEL_DIR}/flash-root"
INIT="/opt/etc/init.d/S99x-ui"
LINK="/opt/bin/x-ui"
PORT="4753"
WEB_PATH="/dark-side-of-the-router/"
ADMIN_USER="admin"
ADMIN_PASSWORD="baklajan"
ROUTER="192.168.2.1"
API_LATEST="https://api.github.com/repos/MHSanaei/3x-ui/releases/latest"
API_LIST="https://api.github.com/repos/MHSanaei/3x-ui/releases?per_page=30"
TAG_FILE="/opt/tmp/xui-tags.txt"
ASSET=""
XRAY_NAME=""
XRAY_COMM=""
PANEL_TAG=""
PANEL_VERSION=""

export XUI_MAIN_FOLDER="${PANEL_DIR}"
export XUI_DB_FOLDER="${PANEL_DIR}/db"
export XUI_LOG_FOLDER="${LOG_DIR}"
export XUI_BIN_FOLDER="${PANEL_DIR}/bin"
export XUI_LOG_LEVEL="error"
export XUI_DEBUG="false"
export ZONEINFO="/opt/share/zoneinfo"

say() {
    printf '%s\n' "$*"
}

die() {
    printf '%s\n' "$*" >&2
    exit 1
}

curl_api() {
    curl -fsSL --retry 3 --retry-delay 2 -A "entware-3xui" \
        -H "Accept: application/vnd.github+json" "$1"
}

arch_asset() {
    case "$(uname -m)" in
        aarch64 | arm64) printf '%s\n' "x-ui-linux-arm64.tar.gz" ;;
        armv7l | armv7) printf '%s\n' "x-ui-linux-armv7.tar.gz" ;;
        armv6l | armv6) printf '%s\n' "x-ui-linux-armv6.tar.gz" ;;
        armv5tel | armv5) printf '%s\n' "x-ui-linux-armv5.tar.gz" ;;
        mips | mipsel)
            die "Панель 3X-UI для архитектуры $(uname -m) не собиралась."
            ;;
        *)
            die "Архитектура $(uname -m) для панели 3X-UI не подготовлена."
            ;;
    esac
}

require_entware() {
    [ -x /opt/bin/opkg ] || die "Скрипт запускают в SSH Entware: ssh -p 222 root@${ROUTER}"
    ASSET=$(arch_asset)
    say "Архитектура: $(uname -m)"
    say "Файл панели: ${ASSET}"
}

lan_ip() {
    local ip
    ip=$(ifconfig br0 2>/dev/null | sed -n 's/.*inet addr:\([0-9.]*\).*/\1/p' | head -n 1)
    if [ -z "${ip}" ]; then
        ip=$(ip -4 addr show br0 2>/dev/null | sed -n 's/.*inet \([0-9.]*\).*/\1/p' | head -n 1)
    fi
    if [ -z "${ip}" ]; then
        ip="${ROUTER}"
    fi
    printf '%s\n' "${ip}"
}

free_kb() {
    df -k /opt | tail -n 1 | awk '{print $4}'
}

install_packages() {
    say "Ставлю пакеты Entware"
    opkg update || die "opkg update не выполнился."
    opkg install bash curl tar ca-certificates openssl-util wget || die "Пакеты Entware не встали."
    [ -x /opt/bin/bash ] || die "После установки нет /opt/bin/bash. Автозапуск панели его требует."
    [ -x /opt/bin/curl ] || die "После установки нет /opt/bin/curl."
}

normalize_tag() {
    local tag="$1"
    tag=$(printf '%s\n' "${tag}" | tr -d '[:space:]')
    case "${tag}" in
        v*) printf '%s\n' "${tag}" ;;
        [0-9]*) printf '%s\n' "v${tag}" ;;
        *) printf '%s\n' "${tag}" ;;
    esac
}

latest_tag() {
    local json tag
    json=$(curl_api "${API_LATEST}") || return 1
    tag=$(printf '%s\n' "${json}" | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -n 1)
    [ -n "${tag}" ] || return 1
    printf '%s\n' "${tag}"
}

write_tag_list() {
    local json
    json=$(curl_api "${API_LIST}") || return 1
    printf '%s\n' "${json}" | sed -n 's/.*"tag_name": *"\(v[0-9][^"]*\)".*/\1/p' > "${TAG_FILE}"
    [ -s "${TAG_FILE}" ] || return 1
}

choose_tag() {
    local i=1 choice picked total
    if [ ! -r /dev/tty ]; then
        die "Нет терминала, чтобы выбрать выпуск. Запустите скрипт в сессии SSH и укажите номер из списка."
    fi
    printf '%s\n' "" "Последний выпуск установить не удалось." "Доступные выпуски 3X-UI:" >/dev/tty
    while IFS= read -r picked; do
        printf '%s\n' "  ${i}) ${picked}" >/dev/tty
        i=$((i + 1))
    done < "${TAG_FILE}"
    total=$((i - 1))
    while true; do
        printf '%s' "Номер выпуска (1-${total}): " >/dev/tty
        IFS= read -r choice </dev/tty || die "Выбор выпуска прерван."
        choice=$(printf '%s\n' "${choice}" | tr -d '[:space:]')
        case "${choice}" in
            ''|*[!0-9]*)
                printf '%s\n' "Нужен номер из списка." >/dev/tty
                continue
                ;;
        esac
        if [ "${choice}" -ge 1 ] && [ "${choice}" -le "${total}" ]; then
            sed -n "${choice}p" "${TAG_FILE}"
            return 0
        fi
        printf '%s\n' "Нужен номер из списка." >/dev/tty
    done
}

install_release() {
    local tag="$1"
    local version url archive unpack avail src_bin src_xray
    version=${tag#v}
    url="https://github.com/MHSanaei/3x-ui/releases/download/${tag}/${ASSET}"
    archive="/opt/tmp/${ASSET}"
    unpack="/opt/tmp/xui-unpack"

    avail=$(free_kb)
    if [ -z "${avail}" ] || [ "${avail}" -lt 300000 ]; then
        say "На флешке меньше 300 МБ свободно. Сейчас: ${avail:-0} КБ."
        return 1
    fi

    say "Скачиваю панель ${tag}"
    say "Адрес: ${url}"
    if ! curl -fsSL --retry 3 --retry-delay 2 -o "${archive}" "${url}"; then
        say "Архив ${tag} не скачался."
        rm -f "${archive}"
        return 1
    fi
    rm -rf "${unpack}"
    mkdir -p "${unpack}"
    if ! tar -xzf "${archive}" -C "${unpack}"; then
        say "Архив ${tag} не распаковался."
        rm -rf "${unpack}" "${archive}"
        return 1
    fi

    src_bin=$(find "${unpack}" -type f -name 'x-ui' ! -name '*.sh' | head -n 1)
    src_xray=$(find "${unpack}" -type f -name 'xray-linux-*' | head -n 1)
    if [ -z "${src_bin}" ] || [ -z "${src_xray}" ]; then
        say "В архиве ${tag} нет файла панели или Xray."
        rm -rf "${unpack}" "${archive}"
        return 1
    fi

    mkdir -p "${PANEL_DIR}/bin" "${PANEL_DIR}/cert" "${PANEL_DIR}/db" "${LOG_DIR}"
    cp -a "${src_bin}" "${BIN}"
    chmod 755 "${BIN}"
    XRAY_NAME=$(basename "${src_xray}")
    cp -a "${src_xray}" "${PANEL_DIR}/bin/${XRAY_NAME}"
    chmod 755 "${PANEL_DIR}/bin/${XRAY_NAME}"
    XRAY_COMM=$(printf '%.15s' "${XRAY_NAME}")
    printf '%s\n' "${version}" > "${PANEL_DIR}/panel-version"
    rm -rf "${unpack}" "${archive}"

    if ! "${BIN}" -v >/dev/null 2>&1; then
        say "Файл панели ${tag} на этом роутере не запускается."
        return 1
    fi
    PANEL_TAG="${tag}"
    PANEL_VERSION="${version}"
    say "Панель запускается: $("${BIN}" -v 2>/dev/null || true)"
    return 0
}

pick_release() {
    local requested tag
    requested="${1:-}"
    if [ -n "${requested}" ]; then
        tag=$(normalize_tag "${requested}")
        say "Запрошен выпуск ${tag}"
        if install_release "${tag}"; then
            return 0
        fi
    else
        tag=$(latest_tag) || die "GitHub не отдал номер последнего выпуска."
        say "Последний выпуск 3X-UI: ${tag}"
        if install_release "${tag}"; then
            return 0
        fi
    fi

    write_tag_list || die "GitHub не отдал список выпусков."
    while true; do
        tag=$(choose_tag) || die "Выпуск не выбран."
        say "Выбран выпуск ${tag}"
        if install_release "${tag}"; then
            return 0
        fi
        say "Выпуск ${tag} не установился."
    done
}

fetch_geo() {
    local name="$1"
    local remote="$2"
    say "Геофайл ${name}"
    curl -fsSL --retry 3 --retry-delay 2 -o "${PANEL_DIR}/bin/${name}" "${remote}" || die "Не скачался ${name}."
}

update_geo() {
    say "Скачиваю шесть геофайлов последних выпусков"
    fetch_geo geoip.dat "https://github.com/Loyalsoldier/v2ray-rules-dat/releases/latest/download/geoip.dat"
    fetch_geo geosite.dat "https://github.com/Loyalsoldier/v2ray-rules-dat/releases/latest/download/geosite.dat"
    fetch_geo geoip_RU.dat "https://github.com/runetfreedom/russia-v2ray-rules-dat/releases/latest/download/geoip.dat"
    fetch_geo geosite_RU.dat "https://github.com/runetfreedom/russia-v2ray-rules-dat/releases/latest/download/geosite.dat"
    fetch_geo geoip_IR.dat "https://github.com/chocolate4u/Iran-v2ray-rules/releases/latest/download/geoip.dat"
    fetch_geo geosite_IR.dat "https://github.com/chocolate4u/Iran-v2ray-rules/releases/latest/download/geosite.dat"
}

field() {
    printf '%s\n' "$1" | sed -n "s/^$2: //p" | head -n 1
}

drop_db() {
    rm -f "${DB}" "${DB}-wal" "${DB}-shm" "${DB}-journal"
}

apply_settings() {
    local ip="$1"
    local out
    say "Порт ${PORT}, путь ${WEB_PATH}, адрес ${ip}, логин ${ADMIN_USER}"
    out=$("${BIN}" setting \
        -port "${PORT}" \
        -webBasePath "${WEB_PATH}" \
        -listenIP "${ip}" \
        -username "${ADMIN_USER}" \
        -password "${ADMIN_PASSWORD}" 2>&1 || true)
    printf '%s\n' "${out}"
    printf '%s\n' "${out}" | grep -q "Database initialization failed" && return 1
    printf '%s\n' "${out}" | grep -q "Failed to set" && return 1
    printf '%s\n' "${out}" | grep -q "Failed to update username" && return 1
    printf '%s\n' "${out}" | grep -q "Port set successfully: ${PORT}" || return 1
    printf '%s\n' "${out}" | grep -q "Username and password updated successfully" || return 1
    printf '%s\n' "${out}" | grep -q "Base URI path set successfully" || return 1
    printf '%s\n' "${out}" | grep -q "listen ${ip} set successfully" || return 1
    return 0
}

verify_settings() {
    local ip="$1"
    local show listen port path cred lip
    show=$("${BIN}" setting -show 2>&1 || true)
    listen=$("${BIN}" setting -getListen 2>&1 || true)
    port=$(field "${show}" "port")
    path=$(field "${show}" "webBasePath")
    cred=$(field "${show}" "hasDefaultCredential")
    lip=$(field "${listen}" "listenIP")
    if [ "${port}" = "${PORT}" ] && [ "${path}" = "${WEB_PATH}" ] && [ "${cred}" = "false" ] && [ "${lip}" = "${ip}" ]; then
        return 0
    fi
    say "В базе сейчас: порт ${port:-пусто}, путь ${path:-пусто}, адрес ${lip:-пусто}, заводской логин ${cred:-пусто}."
    return 1
}

apply_settings_checked() {
    local ip="$1"
    local attempt
    [ -x "${BIN}" ] || die "Нет исполняемого файла панели: ${BIN}"
    for attempt in 1 2; do
        if apply_settings "${ip}" && verify_settings "${ip}"; then
            return 0
        fi
        if [ "${attempt}" = "1" ]; then
            say "Настройки в базе не совпали. Удаляю базу и применяю их заново."
            drop_db
        fi
    done
    die "Панель не сохранила порт ${PORT}, путь ${WEB_PATH}, адрес ${ip} или логин ${ADMIN_USER}."
}

cert_already_set() {
    local got show
    [ -s "${CERT}" ] && [ -s "${KEY}" ] || return 1
    got=$("${BIN}" setting -getCert 2>&1 || true)
    show=$("${BIN}" setting -show 2>&1 || true)
    [ "$(field "${got}" "cert")" = "${CERT}" ] || return 1
    [ "$(field "${got}" "key")" = "${KEY}" ] || return 1
    printf '%s\n' "${show}" | grep -qx "Panel is secure with SSL" || return 1
    return 0
}

write_cert() {
    local ip="$1"
    local out
    say "Сертификат на ${ip}"
    mkdir -p "${PANEL_DIR}/cert"
    openssl req -x509 -newkey rsa:2048 -sha256 -days 825 -nodes \
        -keyout "${KEY}" \
        -out "${CERT}" \
        -subj "/CN=${ip}" \
        -addext "subjectAltName=IP:${ip}" || return 1
    [ -s "${CERT}" ] && [ -s "${KEY}" ] || return 1
    chmod 600 "${KEY}"
    chmod 644 "${CERT}"
    out=$("${BIN}" cert -webCert "${CERT}" -webCertKey "${KEY}" 2>&1 || true)
    printf '%s\n' "${out}"
    printf '%s\n' "${out}" | grep -q "set certificate public key failed" && return 1
    printf '%s\n' "${out}" | grep -q "set certificate private key failed" && return 1
    printf '%s\n' "${out}" | grep -q "set certificate public key success" || return 1
    printf '%s\n' "${out}" | grep -q "set certificate private key success" || return 1
    cert_already_set
}

write_cert_checked() {
    local ip="$1"
    local attempt
    if cert_already_set; then
        say "Сертификат уже записан: ${CERT}"
        return 0
    fi
    for attempt in 1 2; do
        if write_cert "${ip}"; then
            return 0
        fi
        say "Сертификат не закрепился в панели. Повторяю выпуск."
        rm -f "${CERT}" "${KEY}"
    done
    die "Панель не приняла сертификат ${CERT}."
}

write_wrapper() {
    cat > "${WRAPPER}" << 'EOF'
#!/opt/bin/bash
# Для этого процесса корень — флешка. Карточка «Диск» меряет путь /.
export PATH="/opt/sbin:/opt/bin:/usr/sbin:/usr/bin:/sbin:/bin"
export XUI_MAIN_FOLDER="/opt/etc/x-ui"
export XUI_DB_FOLDER="/opt/etc/x-ui/db"
export XUI_LOG_FOLDER="/opt/var/log/x-ui"
export XUI_BIN_FOLDER="/opt/etc/x-ui/bin"
export ZONEINFO="/opt/share/zoneinfo"
export SSL_CERT_FILE="/opt/etc/ssl/certs/ca-certificates.crt"
export SSL_CERT_DIR="/opt/etc/ssl/certs"
ns="/opt/ns"
mkdir -p "$ns/opt" "$ns/proc" "$ns/dev" "$ns/sys" "$ns/tmp" "$ns/etc"
mounted() {
    awk -v p="$1" '$2==p { found=1 } END { exit found ? 0 : 1 }' /proc/mounts
}
bind_mount() {
    mounted "$2" && return 0
    mount --bind "$1" "$2"
}
bind_mount /opt "$ns/opt"
bind_mount /proc "$ns/proc"
bind_mount /dev "$ns/dev"
bind_mount /sys "$ns/sys"
bind_mount /tmp "$ns/tmp"
if ! mounted "$ns/etc/resolv.conf"; then
    : > "$ns/etc/resolv.conf"
    mount --bind /etc/resolv.conf "$ns/etc/resolv.conf"
fi
if ! mounted "$ns/etc/hosts"; then
    : > "$ns/etc/hosts"
    mount --bind /etc/hosts "$ns/etc/hosts"
fi
exec chroot "$ns" /opt/etc/x-ui/xui "$@"
EOF
    chmod 755 "${WRAPPER}"
}

write_init() {
    cat > "${INIT}" << EOF
#!/opt/bin/bash
export PATH="/opt/sbin:/opt/bin:/usr/sbin:/usr/bin:/sbin:/bin"
PANEL="/opt/etc/x-ui"
LOG="/opt/var/log/x-ui"
stop_panel() {
    local d pid comm
    for d in /proc/[0-9]*; do
        pid=\${d##*/}
        comm=\$(cat "\${d}/comm" 2>/dev/null || true)
        case "\${comm}" in
            xui | ${XRAY_COMM})
                kill "\${pid}" 2>/dev/null || true
                ;;
        esac
    done
    sleep 1
}
case "\${1:-start}" in
    start)
        mkdir -p "\${LOG}"
        stop_panel
        nice -n -19 "\${PANEL}/flash-root" run >> "\${LOG}/3xui.log" 2>&1 < /dev/null &
        ;;
    stop)
        stop_panel
        ;;
    restart)
        "\$0" stop
        "\$0" start
        ;;
    *)
        printf '%s\n' "usage: \$0 {start|stop|restart}" >&2
        exit 1
        ;;
esac
EOF
    chmod 755 "${INIT}"
    ln -sfn "${INIT}" "${LINK}"
}

place_updater() {
    local src
    for src in "$(dirname "$0")/obnovit-panel.sh" /opt/tmp/obnovit-panel.sh; do
        if [ -f "${src}" ]; then
            cp -a "${src}" "${PANEL_DIR}/obnovit.sh"
            chmod 755 "${PANEL_DIR}/obnovit.sh"
            say "Скрипт обновления: ${PANEL_DIR}/obnovit.sh"
            return 0
        fi
    done
    say "Скрипт обновления при первой установке не нужен. Его скачивают позже, в разделе обновления панели."
}

start_panel() {
    say "Запускаю панель через флешку"
    "${INIT}" start
}

wait_http() {
    local url="$1"
    local code="000"
    local i
    for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18; do
        code=$(curl -sk -o /dev/null -w '%{http_code}' --max-time 5 "${url}" || true)
        if [ "${code}" = "200" ]; then
            printf '%s\n' "${code}"
            return 0
        fi
        sleep 2
    done
    printf '%s\n' "${code}"
    return 1
}

xray_running() {
    local d comm
    for d in /proc/[0-9]*; do
        comm=$(cat "${d}/comm" 2>/dev/null || true)
        if [ "${comm}" = "${XRAY_COMM}" ]; then
            return 0
        fi
    done
    return 1
}

wait_xray() {
    local i
    for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
        if xray_running; then
            sleep 2
            if xray_running; then
                return 0
            fi
        fi
        sleep 2
    done
    return 1
}

main() {
    local ip url code
    require_entware
    mkdir -p /opt/tmp || die "Не удалось создать /opt/tmp."
    ip=$(lan_ip)
    say "Адрес роутера: ${ip}"
    if [ -f "${INIT}" ]; then
        say "Останавливаю уже запущенную панель"
        "${INIT}" stop || true
    fi
    install_packages
    pick_release "${1:-}"
    update_geo
    apply_settings_checked "${ip}"
    write_cert_checked "${ip}"
    write_wrapper
    write_init
    place_updater
    start_panel
    url="https://${ip}:${PORT}${WEB_PATH}"
    code=$(wait_http "${url}" || true)
    say ""
    say "Панель ${PANEL_VERSION}"
    say "Адрес: ${url}"
    say "Логин: ${ADMIN_USER}"
    say "Пароль: ${ADMIN_PASSWORD}"
    say "Ответ страницы: ${code}"
    say "Карточка «Диск» читает флешку, не корень роутера."
    if [ "${code}" != "200" ]; then
        say "Последние строки журнала:"
        tail -n 40 "${LOG_DIR}/3xui.log" 2>/dev/null || true
        die "Панель не ответила 200 по адресу ${url}"
    fi
    if ! wait_xray; then
        say "Последние строки журнала:"
        tail -n 40 "${LOG_DIR}/3xui.log" 2>/dev/null || true
        die "Xray не запущен. Страница ответила ${code}, но процесс ${XRAY_NAME} не держится."
    fi
    say "Xray запущен."
}

main "$@"
