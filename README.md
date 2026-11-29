# Entware и последняя панель 3X-UI

Инструкция и установка сделаны 29 ноября 2026 года. Прошивка роутера на этот день — **5.1.10**. Модель — Netcraze Ultra NC-1812, архитектура `aarch64`.

Панель работает. Страница:

```text
https://192.168.2.1:4753/dark-side-of-the-router/
```

Логин `admin`, пароль `baklajan`. Выпуск панели — **3.11.0**, его скрипт взял как последний на GitHub. Если у другого роутера адрес `192.168.1.1`, в ссылке меняется только адрес: порт и путь те же.

## Что сделали по шагам

1. Составили план: роутер Netcraze или Keenetic, флешка EXT4, Entware, последний выпуск 3X-UI с GitHub. Официальный установщик панели рассчитан на сервер Linux. На роутере архив скачивают и адаптируют под флешку.
2. Зафиксировали постоянные параметры панели: порт `4753`, путь `/dark-side-of-the-router/`, логин `admin`, пароль `baklajan`. Адрес скрипт читает у интерфейса `br0`.
3. Написали инструкцию оператора. Роутер обновляют до 5.1.10 кнопкой «Обновить NDMS» в «Управление» → «Общие настройки». Затем ставят компоненты для USB, EXT4, SMB и OPKG. Подробный список — в [docs/01-operator-router-i-fleshka.md](docs/01-operator-router-i-fleshka.md).
4. Флешку размечают в самом роутере: «Управление» → «Накопители и устройства», файловая система EXT4. Ждут состояния «Подключено» и «Активно». Встроенное хранилище и SWAP не выбирают.
5. Оператор вручную создаёт в корне флешки папку `install` и кладёт туда один архив Entware, без распаковки. Для ARM, в том числе для NC-1812, это [aarch64-installer.tar.gz](https://bin.entware.net/aarch64-k3.10/installer/aarch64-installer.tar.gz). Для MIPS — [mipsel-installer.tar.gz](https://bin.entware.net/mipselsf-k3.4/installer/mipsel-installer.tar.gz) или [mips-installer.tar.gz](https://bin.entware.net/mipssf-k3.4/installer/mips-installer.tar.gz).
6. В разделе OPKG оператор выбирает эту флешку и сохраняет настройки. Роутер сам ставит Entware. Оболочка открывается на порту **222**, потому что порт 22 занят прошивкой. Логин `root`, пароль по умолчанию `keenetic`.
7. При повторной установке старый ключ порта 222 мешает входу. На компьютере оператора его удаляют и подключаются снова:

```bash
ssh-keygen -R '[192.168.2.1]:222'
ssh -p 222 root@192.168.2.1
```

8. Проверили вход в Entware. `opkg` лежит в `/opt/bin/opkg`, архитектура `aarch64`, флешка смонтирована, свободно около 14 ГБ.
9. Написали [scripts/ustanovit-panel.sh](scripts/ustanovit-panel.sh) и запустили его внутри Entware. Скрипт поставил пакеты, напечатал последний выпуск **3.11.0**, скачал `x-ui-linux-arm64.tar.gz`, разложил панель на флешке и запустил её так, чтобы карточка «Диск» показывала флешку. Сертификат выпущен на `192.168.2.1`. Скачаны шесть геофайлов: `geoip.dat`, `geosite.dat`, `geoip_RU.dat`, `geosite_RU.dat`, `geoip_IR.dat`, `geosite_IR.dat`. Страница ответила 200, процесс Xray запущен.
10. Панель проверена в браузере: вход открывается, страница работает.

Если последний выпуск когда-нибудь не встанет, `scripts/ustanovit-panel.sh` печатает список выпусков с GitHub и ждёт номер. Выбранный выпуск скрипт так же адаптирует под Entware на флешке.

Полная карта папок и файлов — в [description.md](description.md).

## Файлы проекта

| Путь | Зачем |
| --- | --- |
| [description.md](description.md) | Какой файл за что отвечает и где он выполняется |
| [docs/plan.md](docs/plan.md) | План по этапам, от подготовки роутера до запуска панели |
| [docs/01-operator-router-i-fleshka.md](docs/01-operator-router-i-fleshka.md) | Инструкция оператора: прошивка, компоненты, флешка, папка `install`, вход на порт 222 |
| [docs/arhitektury.md](docs/arhitektury.md) | Какой архив Entware и какой файл панели брать для ARM и MIPS |
| [scripts/pokazat-vypusk.sh](scripts/pokazat-vypusk.sh) | Показывает последний выпуск 3X-UI и имя файла для архитектуры |
| [scripts/skachat-ustanovshchik-entware.sh](scripts/skachat-ustanovshchik-entware.sh) | Скачивает установщик Entware в «Загрузки» или в указанную папку. На флешку его кладёт оператор |
| [scripts/ustanovit-panel.sh](scripts/ustanovit-panel.sh) | Ставит панель в уже работающую оболочку Entware |

Повторная установка панели в уже открытой оболочке:

```bash
scp -O -P 222 scripts/ustanovit-panel.sh root@192.168.2.1:/opt/tmp/
ssh -p 222 root@192.168.2.1
sh /opt/tmp/ustanovit-panel.sh
```
