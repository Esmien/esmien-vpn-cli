#!/usr/bin/env bash
# Установка без пакетного менеджера: sudo ./install.sh
# Ставит в /usr/local, юниты — в /etc/systemd/system.
set -euo pipefail

prefix=${PREFIX:-/usr/local}
lib=$prefix/lib/esmien-vpn
here=$(cd "$(dirname "$0")" && pwd)

if [ "$(id -u)" -ne 0 ]
then
    echo "нужен root: sudo ./install.sh" >&2
    exit 1
fi

install -d -m 755 "$prefix/bin" "$lib" \
    "$prefix/share/doc/esmien-vpn" \
    "$prefix/share/bash-completion/completions" \
    "$prefix/share/zsh/site-functions"
install -d -m 700 /etc/mihomo

install -m 755 "$here/bin/vpn"                  "$prefix/bin/vpn"
install -m 755 "$here/libexec/vpn-sub-edit"     "$lib/vpn-sub-edit"
install -m 755 "$here/libexec/vpn-sub-update"   "$lib/vpn-sub-update"
install -m 755 "$here/libexec/merge_profile.py" "$lib/merge_profile.py"
install -m 644 "$here/README.md"                "$prefix/share/doc/esmien-vpn/README.md"
install -m 644 "$here/completions/vpn.bash"     "$prefix/share/bash-completion/completions/vpn"
install -m 644 "$here/completions/_vpn"         "$prefix/share/zsh/site-functions/_vpn"
install -m 644 "$here/systemd/mihomo.service"        /etc/systemd/system/mihomo.service
install -m 644 "$here/systemd/mihomo-update.service" /etc/systemd/system/mihomo-update.service
install -m 644 "$here/systemd/mihomo-update.timer"   /etc/systemd/system/mihomo-update.timer

if [ -d /run/systemd/system ]
then
    systemctl daemon-reload
fi

cat <<'MSG'
Установлено в /usr/local.

Первый запуск:
  sudo vpn setup 'https://<хост>/sub/<токен>'

Удаление:
  sudo ./uninstall.sh            (оставит профиль и движок)
  sudo ./uninstall.sh --purge    (сотрёт /etc/mihomo и /opt/mihomo)
MSG
