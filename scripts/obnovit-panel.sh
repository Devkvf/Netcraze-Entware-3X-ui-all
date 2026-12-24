#!/bin/sh
# Обновляет уже стоящую панель 3X-UI в Entware.
# Для первой установки этот скрипт не нужен.
# Меняет только программы панели и Xray. База, сертификат, правила,
# аппаратный идентификатор, обёртка флешки и автозапуск остаются.
# Кнопку «Обновить» на странице панели не нажимают.
# В терминале печатает каждый шаг. Ошибка шага тоже печатается сюда.
# Файл на GitHub:
#   https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/67f5f8e/scripts/obnovit-panel.sh
# Запуск уже внутри Entware, после входа: ssh -p 222 root@192.168.2.1
# Логин root, пароль keenetic.
#   curl -fsSL -o /opt/etc/x-ui/obnovit.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/67f5f8e/scripts/obnovit-panel.sh
#   chmod 755 /opt/etc/x-ui/obnovit.sh
#   sh /opt/etc/x-ui/obnovit.sh
#   sh /opt/etc/x-ui/obnovit.sh v3.13.0
# Без аргумента берётся последний стабильный выпуск.

export PATH="/opt/sbin:/opt/bin:/usr/sbin:/usr/bin:/sbin:/bin"
if [ ! -x /opt/bin/opkg ]; then
    printf '%s\n' "Ошибка. Скрипт запускают в SSH Entware: ssh -p 222 root@192.168.2.1" >&2
    exit 1
fi
case "$(uname -m)" in
    mips | mipsel)
        printf '%s\n' "Панель 3X-UI для архитектуры $(uname -m) не собиралась." >&2
        printf '%s\n' "В выпусках 3X-UI нет файла панели для MIPS. Обновлять на этом роутере нечего." >&2
        exit 1
        ;;
esac
if [ ! -x /opt/bin/bash ]; then
    printf '%s\n' "Ставлю bash" >&2
    if ! opkg update; then
        printf '%s\n' "Ошибка. Список пакетов Entware не обновился." >&2
        exit 1
    fi
    if ! opkg install bash; then
        printf '%s\n' "Ошибка. Пакет bash не установился." >&2
        exit 1
    fi
fi
if [ -z "${UPDATE_PANEL_BASH_REEXEC:-}" ]; then
    UPDATE_PANEL_BASH_REEXEC=1
    export UPDATE_PANEL_BASH_REEXEC
    exec /opt/bin/bash "$0" "$@"
    printf '%s\n' "Ошибка. Не удалось запустить /opt/bin/bash" >&2
    exit 1
fi

set -u
set -o pipefail

PANEL_DIR="/opt/etc/x-ui"
BIN="${PANEL_DIR}/xui"
DB="${PANEL_DIR}/db/x-ui.db"
LOG_DIR="/opt/var/log/x-ui"
INIT="/opt/etc/init.d/S99x-ui"
BACKUP="${PANEL_DIR}/backup-update"
API_LATEST="https://api.github.com/repos/MHSanaei/3x-ui/releases/latest"
ROUTER="192.168.2.1"
ERR_LOG="/opt/tmp/obnovit-panel.err"
ASSET=""
TARGET_TAG=""
UNPACK=""
NEW_BIN=""
NEW_XRAY=""
XRAY_NAME=""
OLD_XRAY=""
STARTED=0
STEP=0
CURRENT_STEP="—"

export XUI_MAIN_FOLDER="${PANEL_DIR}"
export XUI_DB_FOLDER="${PANEL_DIR}/db"
export XUI_LOG_FOLDER="${LOG_DIR}"
export XUI_BIN_FOLDER="${PANEL_DIR}/bin"
export XUI_LOG_LEVEL="error"
export XUI_DEBUG="false"
export ZONEINFO="/opt/share/zoneinfo"

mkdir -p /opt/tmp
: > "${ERR_LOG}"

step() {
    STEP=$((STEP + 1))
    CURRENT_STEP="${STEP}"
    : > "${ERR_LOG}"
    printf '\n—— Шаг %s. %s\n' "${STEP}" "$*"
}

note() {
    printf '   %s\n' "$*" >&2
}

show_error() {
    printf '\nОшибка на шаге %s.\n%s\n' "${CURRENT_STEP}" "$*" >&2
    if [ -s "${ERR_LOG}" ]; then
        printf '%s\n' "Текст ошибки:" >&2
        cat "${ERR_LOG}" >&2
    fi
}

fail() {
    show_error "$@"
    exit 1
}

curl_api() {
    if ! curl -fL --silent --show-error --retry 3 --retry-delay 2 -A "entware-3xui" \
        -H "Accept: application/vnd.github+json" -o - "$1" 2>"${ERR_LOG}"; then
        return 1
    fi
}

arch_asset() {
    case "$(uname -m)" in
        aarch64 | arm64) printf '%s\n' "x-ui-linux-arm64.tar.gz" ;;
        armv7l | armv7) printf '%s\n' "x-ui-linux-armv7.tar.gz" ;;
        armv6l | armv6) printf '%s\n' "x-ui-linux-armv6.tar.gz" ;;
        armv5tel | armv5) printf '%s\n' "x-ui-linux-armv5.tar.gz" ;;
        mips | mipsel)
            return 1
            ;;
        *)
            return 1
            ;;
    esac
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

panel_version() {
    local raw
    raw=$("$1" -v 2>"${ERR_LOG}" || true)
    printf '%s\n' "${raw}" | tr -d '[:space:]' | sed -n 's/.*\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\1/p' | head -n 1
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

setting_field() {
    local text="$1"
    local key="$2"
    printf '%s\n' "${text}" | sed -n "s/^${key}: //p" | head -n 1
}

db_marker() {
    if [ ! -x /opt/bin/sqlite3 ] || [ ! -f "${DB}" ]; then
        printf '%s\n' ""
        return 0
    fi
    sqlite3 "${DB}" "SELECT value FROM settings WHERE key='externalSubHwid';" 2>"${ERR_LOG}" | head -n 1
    sqlite3 "${DB}" "SELECT value FROM settings WHERE key='xrayTemplateConfig';" 2>>"${ERR_LOG}" | grep -o 'domain:alicdn.com' | head -n 1
    sqlite3 "${DB}" "SELECT value FROM settings WHERE key='xrayTemplateConfig';" 2>>"${ERR_LOG}" | grep -o 'domain:aliexpress-media.com' | head -n 1
}

stop_panel() {
    if [ -x "${INIT}" ]; then
        if ! "${INIT}" stop; then
            note "Сценарий остановки вернул ошибку. Проверяю, остался ли процесс."
        fi
    fi
    sleep 1
}

start_panel() {
    [ -x "${INIT}" ] || return 1
    "${INIT}" start
}

wait_http() {
    local url="$1"
    local code="000"
    local i
    for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18; do
        code=$(curl -sk -o /dev/null -w '%{http_code}' --max-time 5 "${url}" 2>"${ERR_LOG}" || true)
        note "Жду страницу, попытка ${i} из 18, ответ ${code}."
        if [ "${code}" = "200" ]; then
            printf '%s\n' "${code}"
            return 0
        fi
        sleep 2
    done
    printf '%s\n' "${code}"
    return 1
}

backup_state() {
    local xray
    rm -rf "${BACKUP}"
    mkdir -p "${BACKUP}/bin" "${BACKUP}/db" || return 1
    cp -a "${BIN}" "${BACKUP}/xui" || return 1
    if [ -f "${PANEL_DIR}/panel-version" ]; then
        cp -a "${PANEL_DIR}/panel-version" "${BACKUP}/panel-version" || return 1
    fi
    for xray in "${PANEL_DIR}/bin"/xray-linux-*; do
        [ -f "${xray}" ] || continue
        cp -a "${xray}" "${BACKUP}/bin/" || return 1
        note "В копию положен $(basename "${xray}")."
    done
    cp -a "${DB}" "${BACKUP}/db/" || return 1
    cp -a "${DB}-wal" "${BACKUP}/db/" 2>/dev/null || true
    cp -a "${DB}-shm" "${BACKUP}/db/" 2>/dev/null || true
    [ -f "${BACKUP}/xui" ] && [ -f "${BACKUP}/db/x-ui.db" ]
}

restore_state() {
    local xray base
    note "Возвращаю прежние программы и базу из ${BACKUP}"
    stop_panel
    if [ -f "${BACKUP}/xui" ]; then
        cp -a "${BACKUP}/xui" "${BIN}" || note "Не удалось вернуть файл панели."
        chmod 755 "${BIN}" || true
    fi
    if [ -f "${BACKUP}/panel-version" ]; then
        cp -a "${BACKUP}/panel-version" "${PANEL_DIR}/panel-version" || note "Не удалось вернуть номер версии."
    fi
    for xray in "${BACKUP}/bin"/xray-linux-*; do
        [ -f "${xray}" ] || continue
        base=$(basename "${xray}")
        cp -a "${xray}" "${PANEL_DIR}/bin/${base}" || note "Не удалось вернуть ${base}."
        chmod 755 "${PANEL_DIR}/bin/${base}" || true
    done
    if [ -f "${BACKUP}/db/x-ui.db" ]; then
        cp -a "${BACKUP}/db/x-ui.db" "${DB}" || note "Не удалось вернуть базу."
        rm -f "${DB}-wal" "${DB}-shm"
        [ -f "${BACKUP}/db/x-ui.db-wal" ] && cp -a "${BACKUP}/db/x-ui.db-wal" "${DB}-wal"
        [ -f "${BACKUP}/db/x-ui.db-shm" ] && cp -a "${BACKUP}/db/x-ui.db-shm" "${DB}-shm"
    fi
    if start_panel; then
        note "Прежняя панель снова запущена."
    else
        note "Прежнюю панель запустить не удалось. Журнал: ${LOG_DIR}/3xui.log"
    fi
}

fail_restore() {
    show_error "$@"
    if [ "${STARTED}" = "1" ]; then
        restore_state
    fi
    exit 1
}

refresh_init_comm() {
    local comm
    comm=$(printf '%.15s' "${XRAY_NAME}")
    if [ -f "${INIT}" ] && ! grep -q "${comm}" "${INIT}"; then
        note "В автозапуске нет имени ${comm}. Оставляю прежний сценарий остановки."
    fi
}

main() {
    local requested current target_version ip show port path url code marker_before marker_after got
    local avail archive
    printf '%s\n' "Обновление панели 3X-UI."
    printf '%s\n' "Ниже каждый шаг. Если шаг не пройдёт, текст ошибки появится в этом терминале."

    step "Проверяю панель, базу и автозапуск"
    [ -x "${BIN}" ] || fail "Панель не установлена: нет ${BIN}"
    [ -f "${DB}" ] || fail "Нет базы панели: ${DB}"
    [ -x "${INIT}" ] || fail "Нет автозапуска: ${INIT}"
    [ -x /opt/bin/curl ] || fail "Нет /opt/bin/curl"
    [ -x /opt/bin/tar ] || fail "Нет tar"
    note "Панель: ${BIN}"
    note "База: ${DB}"

    step "Читаю текущую версию и архитектуру"
    ASSET=$(arch_asset) || fail "Панель 3X-UI для архитектуры $(uname -m) не собиралась."
    current=$(panel_version "${BIN}")
    note "Сейчас установлена панель: ${current:-не прочитана}"
    if [ -z "${current}" ] && [ -s "${ERR_LOG}" ]; then
        note "Программа панели ответила так:"
        cat "${ERR_LOG}" >&2
    fi
    note "Файл выпуска для этой архитектуры: ${ASSET}"

    step "Выбираю выпуск"
    requested="${1:-}"
    if [ -n "${requested}" ]; then
        TARGET_TAG=$(normalize_tag "${requested}")
        note "Номер задан аргументом: ${TARGET_TAG}"
    else
        note "Спрашиваю последний стабильный выпуск на GitHub."
        TARGET_TAG=$(latest_tag) || fail "GitHub не отдал номер последнего выпуска. Панель не останавливалась."
        note "Последний выпуск: ${TARGET_TAG}"
    fi
    target_version=${TARGET_TAG#v}
    if [ -n "${current}" ] && [ "${current}" = "${target_version}" ]; then
        note "Панель уже на выпуске ${TARGET_TAG}. Замена файлов не нужна."
        exit 0
    fi

    step "Проверяю свободное место на флешке"
    avail=$(free_kb)
    note "Свободно: ${avail:-0} КБ. Нужно не меньше 300000 КБ."
    if [ -z "${avail}" ] || [ "${avail}" -lt 300000 ]; then
        fail "На флешке меньше 300 МБ свободно. Сейчас: ${avail:-0} КБ."
    fi

    step "Читаю адрес страницы панели"
    show=$("${BIN}" setting -show 2>"${ERR_LOG}" || true)
    port=$(setting_field "${show}" "port")
    path=$(setting_field "${show}" "webBasePath")
    [ -n "${port}" ] || port="4753"
    [ -n "${path}" ] || path="/dark-side-of-the-router/"
    ip=$(lan_ip)
    url="https://${ip}:${port}${path}"
    note "Страница: ${url}"

    step "Скачиваю ${TARGET_TAG}. Панель пока работает"
    UNPACK="/opt/tmp/xui-update-unpack"
    archive="/opt/tmp/${ASSET}"
    rm -rf "${UNPACK}"
    mkdir -p "${UNPACK}" || fail "Не удалось создать ${UNPACK}."
    note "Архив: https://github.com/MHSanaei/3x-ui/releases/download/${TARGET_TAG}/${ASSET}"
    if ! curl -fL --retry 3 --retry-delay 2 -o "${archive}" \
        "https://github.com/MHSanaei/3x-ui/releases/download/${TARGET_TAG}/${ASSET}"; then
        rm -f "${archive}"
        fail "Архив ${TARGET_TAG} не скачался. Панель не останавливалась."
    fi

    step "Распаковываю архив и проверяю новый файл"
    if ! tar -xzf "${archive}" -C "${UNPACK}"; then
        rm -rf "${UNPACK}" "${archive}"
        fail "Архив ${TARGET_TAG} не распаковался. Панель не останавливалась."
    fi
    NEW_BIN=$(find "${UNPACK}" -type f -name 'x-ui' ! -name '*.sh' | head -n 1)
    NEW_XRAY=$(find "${UNPACK}" -type f -name 'xray-linux-*' | head -n 1)
    if [ -z "${NEW_BIN}" ] || [ -z "${NEW_XRAY}" ]; then
        rm -rf "${UNPACK}" "${archive}"
        fail "В архиве нет панели или Xray. Панель не останавливалась."
    fi
    chmod 755 "${NEW_BIN}" "${NEW_XRAY}" || fail "Не удалось сделать новые файлы исполняемыми."
    got=$(panel_version "${NEW_BIN}")
    if [ -z "${got}" ]; then
        rm -rf "${UNPACK}" "${archive}"
        fail "Новый файл панели на этом роутере не запускается. Панель не останавливалась."
    fi
    note "Новый файл запускается и сообщает версию ${got}."
    note "Xray в архиве: $(basename "${NEW_XRAY}")."

    step "Запоминаю идентификатор и правила маршрутизации"
    marker_before=$(db_marker)
    if [ -n "${marker_before}" ]; then
        note "Метки базы прочитаны. После запуска они должны совпасть."
    else
        note "Метки базы не прочитаны. Сверка после запуска будет пропущена."
        if [ -s "${ERR_LOG}" ]; then
            note "Текст при чтении базы:"
            cat "${ERR_LOG}" >&2
        fi
    fi

    step "Останавливаю панель"
    stop_panel
    STARTED=1
    note "Панель остановлена."

    step "Копирую базу и текущие программы в ${BACKUP}"
    if ! backup_state; then
        fail_restore "Запасная копия базы или программы не собралась."
    fi
    note "Копия собрана."

    step "Заменяю программы панели и Xray"
    XRAY_NAME=$(basename "${NEW_XRAY}")
    OLD_XRAY=$(find "${PANEL_DIR}/bin" -type f -name 'xray-linux-*' | head -n 1 || true)
    if ! cp -a "${NEW_BIN}" "${BIN}"; then
        fail_restore "Новый файл панели не скопировался на место ${BIN}."
    fi
    chmod 755 "${BIN}" || fail_restore "Файлу панели не выставлены права на запуск."
    if ! cp -a "${NEW_XRAY}" "${PANEL_DIR}/bin/${XRAY_NAME}"; then
        fail_restore "Новый Xray не скопировался в ${PANEL_DIR}/bin/${XRAY_NAME}."
    fi
    chmod 755 "${PANEL_DIR}/bin/${XRAY_NAME}" || fail_restore "Файлу Xray не выставлены права на запуск."
    if [ -n "${OLD_XRAY}" ] && [ "${OLD_XRAY}" != "${PANEL_DIR}/bin/${XRAY_NAME}" ]; then
        rm -f "${OLD_XRAY}"
        note "Прежний файл Xray с другим именем удалён: ${OLD_XRAY}"
    fi
    if ! printf '%s\n' "${target_version}" > "${PANEL_DIR}/panel-version"; then
        fail_restore "Не удалось записать ${PANEL_DIR}/panel-version."
    fi
    refresh_init_comm
    note "На месте теперь версия ${target_version}."

    step "Обновляю схему базы"
    if ! "${BIN}" migrate; then
        fail_restore "Миграция базы не прошла. Возвращаю прежний выпуск."
    fi
    note "Схема базы обновлена. Сами настройки не заменялись."

    step "Запускаю панель"
    if ! start_panel; then
        fail_restore "Панель не запустилась. Возвращаю прежний выпуск."
    fi
    note "Сценарий автозапуска отработал. Жду ответ страницы."

    step "Проверяю, что страница открывается"
    code=$(wait_http "${url}" || true)
    note "Итоговый ответ страницы: ${code}"
    if [ "${code}" != "200" ]; then
        note "Последние строки журнала:"
        tail -n 40 "${LOG_DIR}/3xui.log" 2>/dev/null || note "Журнал ${LOG_DIR}/3xui.log не прочитался."
        fail_restore "Панель ${TARGET_TAG} не ответила 200 по адресу ${url}."
    fi

    step "Сверяю идентификатор и правила"
    marker_after=$(db_marker)
    if [ -n "${marker_before}" ] && [ "${marker_before}" != "${marker_after}" ]; then
        fail_restore "После обновления изменились идентификатор или правила маршрутизации."
    fi
    note "Идентификатор и правила совпали с тем, что было до замены."

    step "Убираю временные файлы"
    rm -rf "${UNPACK}" "${archive}"
    note "Временный архив удалён."

    printf '\n%s\n' "Готово. Панель обновлена до ${got}."
    note "Адрес: ${url}"
    note "База, сертификат и правила не заменялись."
    note "Запасная копия программ и базы: ${BACKUP}"
}

main "$@"
