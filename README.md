# esmien-vpn-cli

CLI для постоянного VPN на Ubuntu: **mihomo в TUN-режиме как systemd-служба**.
Никаких окон, трея и профилей в настройках GNOME — туннель поднимается при
загрузке и перехватывает трафик интерфейсом `esmien0`. Профиль тянется по
подписке и обновляется раз в сутки.

Пакет: `esmien-vpn` (deb, `Architecture: all`). Движок mihomo в пакет не
входит — он скачивается командой `vpn engine install` с официальных релизов
MetaCubeX (amd64-compatible / arm64 / armv7).

## Требования

- Ubuntu 22.04+ (или другой Debian-совместимый дистрибутив) с systemd;
- root (TUN требует прав);
- исходящий доступ к `github.com` и к вашему хосту подписки;
- `curl`, `python3`, `iproute2` (в deb-зависимостях).

## Установка

**Из deb** (рекомендуется):

Готовый пакет последней версии лежит в `dist/` прямо в репозитории.

```bash
make deb                                  # или взять готовый из dist/
sudo apt install ./dist/esmien-vpn_1.0.0_all.deb
```

**Из исходников, без пакетного менеджера:**

```bash
git clone <repo> esmien-vpn-cli
cd esmien-vpn-cli
sudo ./install.sh          # ставит в /usr/local
```

## Первый запуск

Одна команда делает всё: движок, ссылка подписки, сборка профиля, включение.

```bash
sudo vpn setup 'https://vpn.esmien.ru:8443/sub/<токен>'
```

Если движок уже стоит, а нужна только ссылка:

```bash
sudo vpn engine install                  # mihomo в /opt/mihomo/mihomo
sudo vpn edit 'https://.../sub/<токен>'
sudo vpn on
```

Проверка после перезагрузки:

```bash
ip -br addr show esmien0        # 198.18.0.1/30
curl -s https://api.ipify.org   # выходной IP, не домашний
```

## Команды

```
sudo vpn setup [url]     всё сразу: движок, ссылка, служба, включение
sudo vpn on              обновить профиль, закрыть FlClash, поднять туннель
sudo vpn off             снять туннель (FlClash снова свободен)
sudo vpn status          профиль (имя и хвост токена), служба, tun, конфиг, IP
sudo vpn edit            сменить ссылку — спросит и проверит
sudo vpn edit <url>      то же одной строкой: /sub/<токен>, /u/<токен> или токен
sudo vpn edit -          ссылка из stdin
sudo vpn edit --show     показать текущую ссылку целиком
sudo vpn update          пересобрать профиль без включения туннеля
sudo vpn engine status|install
sudo vpn help
vpn version
```

`vpn` без аргументов = `vpn status`. Автодополнение работает в bash и zsh.

## Кого трогает при запуске

- Установка пакета, служба `mihomo` при загрузке и таймер обновления **никого не ищут
  и не убивают** — юнит запускает только сам mihomo.
- `vpn on` / `vpn setup` освобождают порт `7890` (mixed-port из профиля) и проверяют
  интерфейсы `FlClash*` / `Hiddify*`:
  - порт держит Clash-клиент — ему уходит `SIGTERM`, только этому процессу;
  - порт держит посторонний процесс — отказ с именем и PID, ничего не убивается;
  - `VPN_KEEP_CLIENTS=1 sudo vpn on` — не трогать никого, только сообщить.
- Никакого `pkill -f flclash` больше нет: совпадение по подстроке в командной строке
  могло убить редактор, grep или установщик, где просто встречается это слово.

## Как устроено

```
/etc/mihomo/sub.url  ->  vpn update  ->  /etc/mihomo/config.yaml
   (ссылка)            (скачать, собрать,     (рабочий конфиг mihomo)
                        проверить, подменить)
```

- Ссылка подписки лежит в `/etc/mihomo/sub.url` (0600), в скриптах её нет.
- Скачивание идёт с `User-Agent: ClashMeta/1.19.33`: по нему сервер отдаёт
  `clash.yaml`. С обычным `curl` придёт base64-список узлов, mihomo его не читает.
- В профиль добавляются `dns.listen: 0.0.0.0:1053` и блок `tun:` — без них
  перехват трафика не работает (`libexec/merge_profile.py`, идемпотентен).
- Новый конфиг проверяется через `mihomo -t` и только потом заменяет рабочий:
  битый профиль не уронит туннель.
- Обновление: таймер `mihomo-update.timer` в 04:00 (±30 мин) плюс каждый
  `vpn on`/`vpn edit`. Если туннель выключен, рестарта нет — сам не поднимется.
- Имя профиля берётся из заголовка `profile-title` и хранится в `sub.name`,
  поэтому `vpn status` печатает `Esmien VPN (Игорь) (…c6qM)`, а не uuid.

## Файлы

| Путь | Что это |
|---|---|
| `/usr/bin/vpn` | сама CLI |
| `/usr/lib/esmien-vpn/` | `vpn-sub-edit`, `vpn-sub-update`, `merge_profile.py` |
| `/etc/systemd/system/mihomo.service` | служба туннеля |
| `/etc/systemd/system/mihomo-update.{service,timer}` | суточное обновление профиля |
| `/etc/mihomo/sub.url`, `sub.name` | ссылка подписки и имя, 0600 |
| `/etc/mihomo/config.yaml` | действующий конфиг mihomo |
| `/opt/mihomo/mihomo` | бинарник движка (скачивается, не из пакета) |
| `/usr/share/doc/esmien-vpn/README.md` | этот файл |

## Удаление

**deb:**

```bash
sudo apt remove esmien-vpn      # снять программу; профиль и токен остаются
sudo apt purge esmien-vpn       # снять и стереть /etc/mihomo + /opt/mihomo
```

**из исходников:**

```bash
sudo ./uninstall.sh             # файлы программы; профиль и движок остаются
sudo ./uninstall.sh --purge     # плюс /etc/mihomo и /opt/mihomo
```

Что происходит при удалении:

1. `prerm` останавливает и снимает с автозапуска `mihomo.service` и таймер —
   висящего TUN и маршрутов не остаётся.
2. Пакетные файлы (CLI, юниты, дополнения, документация) удаляются.
3. При `purge` дополнительно стираются профиль, токен и движок.

Результат: `which vpn` пусто, `systemctl status mihomo` — «not found»,
`ip link show esmien0` — «does not exist». Системный IPv6 и сетевые настройки
пакет не меняет, поэтому возвращать после удаления нечего.

## Диагностика

- `vpn on` → «служба не стартовала»: `journalctl -u mihomo -n 30 --no-pager`.
- `bind: address already in use` на `127.0.0.1:7890` или
  `add route 0: file exists`: работает второй Clash-клиент (FlClash, Hiddify).
  `vpn on` сам снимает такой конфликт, если порт держит именно Clash-клиент;
  если автозапуск возвращает FlClash после `vpn off` — уберите его из
  `~/.config/autostart/`.
- `vpn status` показывает `tun: нет`: смотреть журнал, интерфейс не создан.
- Профиль не обновляется: `sudo bash -x /usr/lib/esmien-vpn/vpn-sub-update`.
- Вставили ссылку `/u/<токен>` — `vpn edit` сам переставит на `/sub/<токен>`.

## Чем это не является

- **Нет killswitch.** Туннель упал — трафик идёт напрямую. Это осознанный
  выбор; `strict-route: true` закрывает только утечку при смене аплинка.
- **Нет ручного выбора сервера.** Выход выбирает вход по правилам подписки
  (Эстония по умолчанию, Франция для Google, московский узел для RU-сайтов).
- **IPv6 не трогает.** Профиль приходит с `ipv6: false`, но системный IPv6
  пакет не отключает — если нужен полный перехват, это отдельная настройка
  (`net.ipv6.conf.all.disable_ipv6=1`).
