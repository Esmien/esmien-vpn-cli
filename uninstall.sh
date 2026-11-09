#!/usr/bin/env bash
# Удаление установки из /usr/local: sudo ./uninstall.sh [--purge]
set -uo pipefail

prefix=${PREFIX:-/usr/local}
lib=$prefix/lib/esmien-vpn
purge=no
if [ "${1:-}" = "--purge" ]
then
    purge=yes
fi

if [ "$(id -u)" -ne 0 ]
then
    echo "нужен root: sudo ./uninstall.sh" >&2
    exit 1
fi

if [ -d /run/systemd/system ]
then
    systemctl stop mihomo-update.timer 2>/dev/null
    systemctl stop mihomo.service 2>/dev/null
    systemctl disable mihomo-update.timer 2>/dev/null
    systemctl disable mihomo.service 2>/dev/null
fi

rm -f "$prefix/bin/vpn" \
      "$lib/vpn-sub-edit" "$lib/vpn-sub-update" "$lib/merge_profile.py" \
      "$prefix/share/bash-completion/completions/vpn" \
      "$prefix/share/zsh/site-functions/_vpn" \
      /etc/systemd/system/mihomo.service \
      /etc/systemd/system/mihomo-update.service \
      /etc/systemd/system/mihomo-update.timer
rmdir "$lib" 2>/dev/null
rm -rf "$prefix/share/doc/esmien-vpn"

if [ "$purge" = yes ]
then
    rm -rf /etc/mihomo /opt/mihomo /var/lib/esmien-vpn
    echo "==> профиль, токен и движок удалены"
else
    echo "==> профиль /etc/mihomo и движок /opt/mihomo оставлены (--purge стирает и их)"
fi

if [ -d /run/systemd/system ]
then
    systemctl daemon-reload
fi

echo "==> удалено"
