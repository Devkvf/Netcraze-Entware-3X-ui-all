#!/bin/sh
# Скачивает установщик Entware на компьютер оператора.
# Сам Entware этот скрипт не ставит: файл на флешку оператор кладёт
# через веб-интерфейс роутера, в папку install.
#
# Файл на GitHub:
#   https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/skachat-ustanovshchik-entware.sh
# По умолчанию архив попадает в «Загрузки».
#   curl -fsSL -o /tmp/skachat-ustanovshchik-entware.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/skachat-ustanovshchik-entware.sh
#   chmod 755 /tmp/skachat-ustanovshchik-entware.sh
#   sh /tmp/skachat-ustanovshchik-entware.sh aarch64
#   sh /tmp/skachat-ustanovshchik-entware.sh mipsel
#   sh /tmp/skachat-ustanovshchik-entware.sh mips

set -eu

arch="${1:-}"
dest_dir="${2:-}"

case "$arch" in
    aarch64 | arm64)
        url="https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz"
        name="aarch64-installer.tar.gz"
        ;;
    mipsel)
        url="https://bin.entware.net/mipselsf-k3.4/installer/mipsel-installer.tar.gz"
        name="mipsel-installer.tar.gz"
        ;;
    mips)
        url="https://bin.entware.net/mipssf-k3.4/installer/mips-installer.tar.gz"
        name="mips-installer.tar.gz"
        ;;
    "")
        printf '%s\n' "Укажите архитектуру: aarch64, mipsel или mips." >&2
        printf '%s\n' "Второй аргумент — папка для файла. Без него скрипт спрашивает путь, Enter оставляет «Загрузки»." >&2
        exit 1
        ;;
    *)
        printf '%s\n' "Для ${arch} адрес установщика ещё не внесён. Сейчас скачиваются aarch64, mipsel и mips." >&2
        exit 1
        ;;
esac

if ! command -v curl >/dev/null 2>&1; then
    printf '%s\n' "Нужна программа curl." >&2
    exit 1
fi

downloads="${HOME}/Downloads"
if [ -z "$dest_dir" ]; then
    if [ -r /dev/tty ]; then
        printf '%s' "Куда сохранить ${name}? Enter — Загрузки (${downloads}): " >/dev/tty
        IFS= read -r dest_dir </dev/tty || dest_dir=""
    fi
fi
if [ -z "$dest_dir" ]; then
    dest_dir="$downloads"
fi

case "$dest_dir" in
    "~") dest_dir="$HOME" ;;
    "~/"*) dest_dir="${HOME}/${dest_dir#~/}" ;;
esac

if [ ! -d "$dest_dir" ]; then
    printf '%s\n' "Папки нет: ${dest_dir}" >&2
    exit 1
fi

out="${dest_dir%/}/${name}"

printf '%s\n' "Скачиваю ${name}"
printf '%s\n' "Адрес: ${url}"
curl -fL --retry 3 --retry-delay 2 -o "$out" "$url"
printf '%s\n' "Файл: ${out}"
printf '%s\n' "Скрипт Entware не устанавливает."
printf '%s\n' "Откройте проводник флешки EXT4 в веб-интерфейсе роутера и положите этот архив в папку install. Распаковывать его не нужно."
printf '%s\n' "Затем в разделе OPKG выберите эту флешку и сохраните настройки. Установку выполнит сам роутер."
