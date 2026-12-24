#!/bin/sh
# Печатает последний выпуск 3X-UI и файл архива для архитектуры роутера.
# Файл на GitHub:
#   https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/pokazat-vypusk.sh
# Запуск на компьютере:
#   curl -fsSL -o /tmp/pokazat-vypusk.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/pokazat-vypusk.sh
#   chmod 755 /tmp/pokazat-vypusk.sh
#   sh /tmp/pokazat-vypusk.sh
#   sh /tmp/pokazat-vypusk.sh aarch64

set -eu

API="https://api.github.com/repos/MHSanaei/3x-ui/releases/latest"
REPO="MHSanaei/3x-ui"

if ! command -v curl >/dev/null 2>&1; then
    printf '%s\n' "Нужна программа curl." >&2
    exit 1
fi

json=$(curl -fsSL --retry 3 --retry-delay 2 "$API") || {
    printf '%s\n' "GitHub не отдал последний выпуск." >&2
    exit 1
}

tag=$(printf '%s\n' "$json" | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -n 1)
published=$(printf '%s\n' "$json" | sed -n 's/.*"published_at": *"\([^"]*\)".*/\1/p' | head -n 1)

if [ -z "$tag" ]; then
    printf '%s\n' "В ответе GitHub нет номера выпуска." >&2
    exit 1
fi

has_asset() {
    printf '%s\n' "$json" | grep -q "\"name\": *\"$1\""
}

asset_for() {
    case "$1" in
        aarch64 | arm64) printf '%s\n' "x-ui-linux-arm64.tar.gz" ;;
        armv7l | armv7) printf '%s\n' "x-ui-linux-armv7.tar.gz" ;;
        armv6l | armv6) printf '%s\n' "x-ui-linux-armv6.tar.gz" ;;
        armv5tel | armv5) printf '%s\n' "x-ui-linux-armv5.tar.gz" ;;
        mipsel) printf '%s\n' "x-ui-linux-mipsle.tar.gz" ;;
        mips) printf '%s\n' "x-ui-linux-mips.tar.gz" ;;
        *)
            printf '%s\n' "Архитектура не из списка: $1. Подходят aarch64, armv7, armv6, armv5, mipsel, mips." >&2
            return 1
            ;;
    esac
}

print_one() {
    arch="$1"
    name=$(asset_for "$arch") || exit 1
    printf '%s\n' "Архитектура: ${arch}"
    if has_asset "$name"; then
        printf '%s\n' "Файл панели: ${name}"
        printf '%s\n' "Адрес: https://github.com/${REPO}/releases/download/${tag}/${name}"
    else
        printf '%s\n' "В выпуске ${tag} нет файла ${name}."
        printf '%s\n' "Entware для этой архитектуры ставится. Панель с GitHub для неё в этом выпуске не опубликована."
    fi
}

printf '%s\n' "Последний выпуск 3X-UI: ${tag}"
printf '%s\n' "Опубликован: ${published}"
printf '%s\n' "Страница: https://github.com/${REPO}/releases/tag/${tag}"

if [ "$#" -eq 0 ]; then
    printf '\n'
    for arch in aarch64 armv7 armv6 armv5 mipsel mips; do
        print_one "$arch"
        printf '\n'
    done
    exit 0
fi

if [ "$#" -ne 1 ]; then
    printf '%s\n' "Укажите одну архитектуру: aarch64, armv7, armv5, mipsel или mips." >&2
    exit 1
fi

printf '\n'
print_one "$1"
