# Описание проекта

Проект ставит на роутер Netcraze или Keenetic оболочку Entware на флешке EXT4 и текущий выпуск панели 3X-UI. Панель собрана для сервера Linux. Здесь её скачивают с GitHub и запускают из Entware так, чтобы она жила на флешке.

Дата описания: 24 декабря 2026. Прошивка, на которой пройдена установка, — 5.1.10. 29 ноября установщик поставил панель 3.11.0. 30 ноября скрипт обновления перевёл её на 3.12.0. 23 декабря тем же скриптом панель обновлена до 3.13.0. База, сертификат и правила при этом остались.

Репозиторий публичный: [https://github.com/Devkvf/Netcraze-Entware-3X-ui-all](https://github.com/Devkvf/Netcraze-Entware-3X-ui-all).

Обычная установка идёт по [README.md](https://github.com/Devkvf/Netcraze-Entware-3X-ui-all/blob/cursor/entware-3xui-installer/README.md). Сначала готовят роутер и Entware. Затем первичная установка панели идёт в два шага: `scripts/podgotovka.sh`, затем `scripts/ustanovit-panel.sh`. Обновление уже стоящей панели вынесено в отдельный раздел: там запускают `scripts/obnovit-panel.sh`. Этот файл объясняет, какой файл за что отвечает и как читается каждая команда.

## Кто что делает

На GitHub лежат тексты и скрипты. Человек руками обновляет прошивку, отмечает компоненты, размечает флешку, создаёт папку `install`, кладёт архив Entware и выбирает флешку в OPKG. Скрипты с компьютера для этого не обязательны: архив Entware можно скачать по прямой ссылке в браузере.

После входа в оболочку Entware первичная установка панели состоит из двух шагов. Сначала запускают `scripts/podgotovka.sh`. Он обновляет список пакетов и ставит сертификаты и `curl`, печатая каждый шаг. Затем скачивают и запускают `scripts/ustanovit-panel.sh`. Он ставит панель и сам берёт последний выпуск 3X-UI. Скрипт `scripts/obnovit-panel.sh` нужен позже, когда панель уже стоит и её программы нужно заменить на следующий выпуск с GitHub.

| Где выполняется | Файл на GitHub | Что делает | Чего не делает |
| --- | --- | --- | --- |
| Роутер, SSH порт 222 | [scripts/podgotovka.sh](https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/podgotovka.sh) | Обновляет список пакетов и ставит `ca-certificates` и `curl` | Не ставит панель и не скачивает её архив |
| Роутер, SSH порт 222 | [scripts/ustanovit-panel.sh](https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/ustanovit-panel.sh) | Ставит панель в Entware и приспосабливает её к флешке | Не ставит Entware и не размечает флешку |
| Роутер, SSH порт 222 | [scripts/obnovit-panel.sh](https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/obnovit-panel.sh) | Заменяет программы панели и Xray на выбранный выпуск | Не трогает базу, сертификат, правила и аппаратный идентификатор |
| Компьютер, по желанию | [scripts/pokazat-vypusk.sh](https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/pokazat-vypusk.sh) | Печатает последний выпуск 3X-UI и имя архива | Ничего не ставит на роутер |
| Компьютер, по желанию | [scripts/skachat-ustanovshchik-entware.sh](https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/skachat-ustanovshchik-entware.sh) | Скачивает архив Entware на компьютер | Не создаёт папку `install` и не запускает установку |

## Дерево

Имена ниже совпадают с файлами в репозитории.

```text
README.md
description.md
.gitignore
docs/
  01-operator-router-i-fleshka.md
  arhitektury.md
  obnovlenie-3.12.0-3.13.0.jpg
scripts/
  podgotovka.sh
  ustanovit-panel.sh
  obnovit-panel.sh
  pokazat-vypusk.sh
  skachat-ustanovshchik-entware.sh
```

Архив Entware в репозиторий не кладут: его скачивают с сервера Entware и переносят на флешку.

## Файлы

### README.md

Главная инструкция. Сначала по ней готовят роутер и Entware. Затем первичная установка панели: шаг 1 — `scripts/podgotovka.sh`, шаг 2 — `scripts/ustanovit-panel.sh`. Обновление уже стоящей панели вынесено в отдельный раздел внизу. Страница на GitHub: [README.md](https://github.com/Devkvf/Netcraze-Entware-3X-ui-all/blob/cursor/entware-3xui-installer/README.md).

### description.md

Этот файл. Карта проекта и подробный разбор команд.

### .gitignore

Не даёт попасть в git служебному `.DS_Store` и локальным заметкам, которые остаются только на компьютере.

### docs/01-operator-router-i-fleshka.md

Подробные нажатия у роутера: вход `admin`, версия 5.1.10, компоненты, флешка EXT4, папка `install`, OPKG, порт 222, логин `root`, пароль `keenetic`. После входа в Entware там же кратко даны два шага первичной установки. Полные команды — в README.

### docs/arhitektury.md

Таблица: какой архив Entware скачать и есть ли файл панели. Для `aarch64` файл панели — `x-ui-linux-arm64.tar.gz`. Для `mips` и `mipsel` в выпуске 3.13.0 сборки панели нет.

### docs/obnovlenie-3.12.0-3.13.0.jpg

Снимок страницы после обновления 23 декабря 2026.

### scripts/podgotovka.sh

Шаг 1 первичной установки. Готовит чистую Entware: `opkg update`, затем `ca-certificates` и `curl`. Перед этим сам добавляет `/opt/bin` в путь поиска. По ходу печатает каждый шаг. Панель не ставит.

### scripts/ustanovit-panel.sh

Шаг 2 первичной установки. Ставит панель внутри Entware. Запускают после `podgotovka.sh`.

### scripts/obnovit-panel.sh

Обновляет уже стоящую панель до следующего выпуска с GitHub. Меняет программы панели и Xray, базу не заменяет.

### scripts/pokazat-vypusk.sh

Показывает последний выпуск 3X-UI. Для обычной установки не обязателен.

### scripts/skachat-ustanovshchik-entware.sh

Скачивает архив Entware на компьютер. Для обычной установки достаточно ссылки в браузере.

## Три разных входа

| Куда входят | Логин | Пароль | Порт |
| --- | --- | --- | --- |
| Веб-страница роутера | `admin` | пароль администратора роутера | обычный вход браузера |
| Оболочка Entware | `root` | `keenetic` | `222` |
| Страница панели | `admin` | `baklajan` | `4753` |

Порт `222` нужен потому, что порт `22` уже занят службой самой прошивки. Когда терминал просит пароль, символы не отображаются.

Команда входа в оболочку:

```bash
ssh -p 222 root@192.168.2.1
```

| Часть строки | Что это |
| --- | --- |
| `ssh` | Программа входа в текстовую оболочку роутера |
| `-p 222` | Порт оболочки Entware. Буква `p` маленькая |
| `root` | Логин Entware по умолчанию |
| `192.168.2.1` | Адрес роутера. Если страница роутера открывается по другому адресу, меняют только его |

Если адрес роутера `192.168.1.1`, страница панели такая: `https://192.168.1.1:4753/dark-side-of-the-router/`.

## Команды первичной установки панели

Их выполняют после того, как оболочка Entware уже работает. Сначала входят: `ssh -p 222 root@192.168.2.1`, пароль `keenetic`. Приглашение к этому моменту выглядит как `~ #`. Каждую команду выполняют отдельно. Скрипт обновления на этом этапе не нужен.

Первичная установка — два шага.

### Шаг 1. scripts/podgotovka.sh

На чистой Entware программы `curl` ещё нет. Поэтому файл сначала скачивают на компьютер по полной ссылке GitHub.

На компьютере:

```bash
# Скачать с GitHub скрипт подготовки Entware.
curl -fL -o ~/Downloads/podgotovka.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/podgotovka.sh
```

```bash
# Скопировать скрипт подготовки на флешку роутера. Порт Entware — 222.
scp -P 222 ~/Downloads/podgotovka.sh root@192.168.2.1:/opt/podgotovka.sh
```

Либо файл кладут в корень флешки через «Управление» → «Накопители и устройства». В оболочке он будет `/opt/podgotovka.sh`. Прямая ссылка для браузера: [https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/podgotovka.sh](https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/podgotovka.sh).

На роутере, после `~ #`:

```bash
# Запустить подготовку. Скрипт сам сделает opkg update и поставит сертификаты и curl.
sh /opt/podgotovka.sh
```

| Часть строки | Что это |
| --- | --- |
| `sh` | Программа, которая читает текст скрипта и выполняет его. На свежей оболочке `bash` ещё может отсутствовать |
| `/opt/podgotovka.sh` | Файл подготовки на флешке |

Скрипт печатает ход работы:

1. `Обновляю список пакетов Entware.` — выполняется `opkg update`.
2. `Ставлю сертификаты и программу curl.` — выполняется `opkg install ca-certificates curl`.
3. `Подготовка завершена.` и `Теперь можно запускать scripts/ustanovit-panel.sh.`

`opkg` — установщик пакетов Entware. `ca-certificates` нужны, чтобы роутер доверял сайту GitHub. `curl` скачивает файл по ссылке.

Если `curl` уже стоит, файл можно скачать сразу в оболочке:

```bash
# Создать временную папку на флешке. /opt — это и есть флешка.
mkdir -p /opt/tmp
```

```bash
# Скачать с GitHub скрипт подготовки.
curl -fsSL -o /opt/tmp/podgotovka.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/podgotovka.sh
```

```bash
# Запустить подготовку из временной папки.
sh /opt/tmp/podgotovka.sh
```

### Шаг 2. scripts/ustanovit-panel.sh

После строки «Подготовка завершена» скачивают установщик панели. Команды набирают на роутере, после `~ #`.

```bash
# Создать временную папку на флешке, если её ещё нет.
mkdir -p /opt/tmp
```

```bash
# Скачать с GitHub скрипт установки панели.
curl -fsSL -o /opt/tmp/ustanovit-panel.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/ustanovit-panel.sh
```

| Часть строки | Что это |
| --- | --- |
| `curl` | Программа скачивания файла |
| `-fsSL` | Скачать тихо, но показать ошибку, если ссылка не открылась, и пройти перенаправления GitHub |
| `-o /opt/tmp/ustanovit-panel.sh` | Куда сохранить файл на флешке |
| длинная ссылка | Адрес скрипта в этом публичном репозитории, ветка `cursor/entware-3xui-installer` |

```bash
# Разрешить запуск скачанного файла.
chmod 755 /opt/tmp/ustanovit-panel.sh
```

`chmod` меняет права файла. Число `755` разрешает запуск.

```bash
# Запустить установку. Скрипт сам возьмёт последний выпуск 3X-UI.
sh /opt/tmp/ustanovit-panel.sh
```

| Часть строки | Что это |
| --- | --- |
| `sh` | Программа, которая читает текст скрипта и выполняет его |
| `/opt/tmp/ustanovit-panel.sh` | Файл, который скачали с GitHub |

Можно указать выпуск явно: `sh /opt/tmp/ustanovit-panel.sh v3.13.0`. Буква `v` входит в номер так, как его публикует GitHub.

Дальше скрипт сам создаёт `/opt/tmp`, читает тип процессора и адрес роутера на входе `br0`. Он ставит `bash`, `curl`, `tar`, `ca-certificates`, `openssl-util` и `wget`, скачивает `x-ui-linux-arm64.tar.gz`, кладёт панель в `/opt/etc/x-ui`, записывает порт `4753`, путь `/dark-side-of-the-router/`, логин `admin`, пароль `baklajan` и выпускает сертификат на адрес роутера. Автозапуск записывается в `/opt/etc/init.d/S99x-ui`.

Повторный запуск сверяет уже записанные порт, путь, адрес и логин. Когда они совпали, базу он оставляет и действующий сертификат заново не выпускает.

После установки в браузере открывают `https://192.168.2.1:4753/dark-side-of-the-router/` и входят логином `admin` и паролем `baklajan`. На этом первичная установка закончена.

## Команды обновления панели

Этот раздел выполняют только когда панель уже установлена. Обновление идёт напрямую с GitHub скриптом `scripts/obnovit-panel.sh`. Сначала снова входят: `ssh -p 222 root@192.168.2.1`, пароль `keenetic`. Затем на роутере:

```bash
# Скачать с GitHub свежий скрипт обновления.
curl -fsSL -o /opt/etc/x-ui/obnovit.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/obnovit-panel.sh
```

```bash
# Разрешить запуск скачанного файла.
chmod 755 /opt/etc/x-ui/obnovit.sh
```

```bash
# Запустить обновление до последнего стабильного выпуска.
sh /opt/etc/x-ui/obnovit.sh
```

Чтобы поставить конкретный выпуск: `sh /opt/etc/x-ui/obnovit.sh v3.13.0`. Если на флешке уже стоит тот же номер, скрипт пишет об этом и файлы не заменяет.

Скрипт меняет программы панели и Xray. База, сертификат, правила и аппаратный идентификатор остаются. Перед заменой он кладёт копию в `/opt/etc/x-ui/backup-update`. Кнопку «Обновить» на странице панели не используют: она ищет службу systemd и файл `x-ui`, а на роутере запуск устроен иначе.

Ход обновления виден в терминале. Каждый этап начинается строкой `—— Шаг N.`:

1. Проверяет, что панель, база и файл автозапуска на месте.
2. Читает текущую версию и тип процессора.
3. Выбирает выпуск: слово из команды или последний номер на GitHub.
4. Проверяет, что на флешке свободно не меньше 300 МБ.
5. Читает адрес страницы панели.
6. Скачивает архив, пока панель ещё работает.
7. Распаковывает архив и проверяет, что новый файл запускается.
8. Запоминает аппаратный идентификатор и правила маршрутизации.
9. Останавливает панель.
10. Копирует базу и текущие программы в `/opt/etc/x-ui/backup-update`.
11. Ставит новые файлы панели и Xray.
12. Обновляет схему базы.
13. Запускает панель прежним автозапуском.
14. Печатает код ответа страницы. Код `200` означает, что страница открылась.
15. Сверяет идентификатор и правила с тем, что было до замены.
16. Удаляет временный архив и пишет строку `Готово`.

Если шаг не проходит, печатается `Ошибка на шаге N.` и текст ошибки. До остановки панели работающий выпуск остаётся включённым. После остановки неудачный шаг возвращает программы и базу из запасной копии.

## Необязательные команды на компьютере

Обычная установка их не требует. Архив Entware скачивают в браузере. Эти команды нужны, если выпуск панели или архив Entware хотят получить через терминал на Mac.

Показать последний выпуск 3X-UI:

```bash
# Скачать с GitHub скрипт показа выпуска.
curl -fsSL -o /tmp/pokazat-vypusk.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/pokazat-vypusk.sh
```

```bash
# Разрешить запуск.
chmod 755 /tmp/pokazat-vypusk.sh
```

```bash
# Показать файл панели для роутера ARM.
sh /tmp/pokazat-vypusk.sh aarch64
```

Скачать архив Entware для роутера ARM:

```bash
# Сохранить архив Entware в папку «Загрузки».
curl -fL -o ~/Downloads/aarch64-installer.tar.gz https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz
```

Скачать архив Entware скриптом проекта:

```bash
# Скачать с GitHub скрипт загрузки установщика Entware.
curl -fsSL -o /tmp/skachat-ustanovshchik-entware.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/skachat-ustanovshchik-entware.sh
```

```bash
# Разрешить запуск.
chmod 755 /tmp/skachat-ustanovshchik-entware.sh
```

```bash
# Скачать архив Entware для роутера ARM в папку «Загрузки».
sh /tmp/skachat-ustanovshchik-entware.sh aarch64
```

На Windows архив Entware скачивают в браузере. Вход в оболочку командой `ssh -p 222 root@192.168.2.1` на Windows тоже работает.

## Как читать ошибку входа

Если компьютер уже подключался к этому роутеру по порту 222, а флешку потом разметили заново, вход может оборваться текстом `WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED`. На компьютере тогда выполняют:

```bash
# Удалить на компьютере старый ключ порта 222.
ssh-keygen -R '[192.168.2.1]:222'
```

Квадратные скобки обязательны: так компьютер хранит адрес вместе с портом. После этой команды снова входят по `ssh -p 222 root@192.168.2.1`.

## Пример выполненного обновления

Ниже полный ход обновления 23 декабря 2026. Скрипт скачали с GitHub, запустили на роутере и дошли до строки `Готово`. Пароль входа в терминал не попадает.

```text
ssh -p 222 root@192.168.2.1
root@192.168.2.1's password:

BusyBox v1.38.0 (2026-05-13 02:19:59 UTC) built-in shell (ash)

~ # curl -fsSL -o /opt/etc/x-ui/obnovit.sh https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/scripts/obnovit-panel.sh
~ # chmod 755 /opt/etc/x-ui/obnovit.sh
~ # sh /opt/etc/x-ui/obnovit.sh
Обновление панели 3X-UI.
Ниже каждый шаг. Если шаг не пройдёт, текст ошибки появится в этом терминале.

—— Шаг 1. Проверяю панель, базу и автозапуск
   Панель: /opt/etc/x-ui/xui
   База: /opt/etc/x-ui/db/x-ui.db

—— Шаг 2. Читаю текущую версию и архитектуру
   Сейчас установлена панель: 3.12.0
   Файл выпуска для этой архитектуры: x-ui-linux-arm64.tar.gz

—— Шаг 3. Выбираю выпуск
   Спрашиваю последний стабильный выпуск на GitHub.
   Последний выпуск: v3.13.0

—— Шаг 4. Проверяю свободное место на флешке
   Свободно: 14344364 КБ. Нужно не меньше 300000 КБ.

—— Шаг 5. Читаю адрес страницы панели
   Страница: https://192.168.2.1:4753/dark-side-of-the-router/

—— Шаг 6. Скачиваю v3.13.0. Панель пока работает
   Архив: https://github.com/MHSanaei/3x-ui/releases/download/v3.13.0/x-ui-linux-arm64.tar.gz
  % Total    % Received % Xferd  Average Speed  Time    Time    Time   Current
                                 Dload  Upload  Total   Spent   Left   Speed
  0      0   0      0   0      0      0      0                              0
100 51.71M 100 51.71M   0      0  8.89M      0   00:05   00:05          9.95M

—— Шаг 7. Распаковываю архив и проверяю новый файл
   Новый файл запускается и сообщает версию 3.13.0.
   Xray в архиве: xray-linux-arm64.

—— Шаг 8. Запоминаю идентификатор и правила маршрутизации
   Метки базы прочитаны. После запуска они должны совпасть.

—— Шаг 9. Останавливаю панель
   Панель остановлена.

—— Шаг 10. Копирую базу и текущие программы в /opt/etc/x-ui/backup-update
   В копию положен xray-linux-arm64.
   Копия собрана.

—— Шаг 11. Заменяю программы панели и Xray
   На месте теперь версия 3.13.0.

—— Шаг 12. Обновляю схему базы
Start migrating database...
2026/12/23 09:43:09 database maintenance: pid=21246 lock_wait_ms=0 acquired=true
Migration done!
   Схема базы обновлена. Сами настройки не заменялись.

—— Шаг 13. Запускаю панель
   Сценарий автозапуска отработал. Жду ответ страницы.

—— Шаг 14. Проверяю, что страница открывается
   Жду страницу, попытка 1 из 18, ответ 000.
   Жду страницу, попытка 2 из 18, ответ 200.
   Итоговый ответ страницы: 200

—— Шаг 15. Сверяю идентификатор и правила
   Идентификатор и правила совпали с тем, что было до замены.

—— Шаг 16. Убираю временные файлы
   Временный архив удалён.

Готово. Панель обновлена до 3.13.0.
   Адрес: https://192.168.2.1:4753/dark-side-of-the-router/
   База, сертификат и правила не заменялись.
   Запасная копия программ и базы: /opt/etc/x-ui/backup-update
~ #
```

По этому выводу видно, что панель была 3.12.0, GitHub отдал 3.13.0, архив `x-ui-linux-arm64.tar.gz` скачался, страница ответила `200` со второй попытки, а идентификатор и правила совпали. Снимок страницы: [docs/obnovlenie-3.12.0-3.13.0.jpg](https://raw.githubusercontent.com/Devkvf/Netcraze-Entware-3X-ui-all/cursor/entware-3xui-installer/docs/obnovlenie-3.12.0-3.13.0.jpg).
