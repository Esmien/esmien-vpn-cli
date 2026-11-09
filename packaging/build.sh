#!/usr/bin/env bash
# Собирает dist/esmien-vpn_<version>_all.deb. Без внешних инструментов, кроме dpkg-deb.
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
version=${VERSION:-1.0.0}
pkg=esmien-vpn
root=$here/build/${pkg}_${version}_all

rm -rf "$root"
install -d "$root/DEBIAN" \
           "$root/usr/bin" \
           "$root/usr/lib/esmien-vpn" \
           "$root/usr/lib/systemd/system" \
           "$root/usr/share/bash-completion/completions" \
           "$root/usr/share/zsh/vendor-completions" \
           "$root/usr/share/doc/$pkg"

install -m 755 "$here/bin/vpn"                        "$root/usr/bin/vpn"
install -m 755 "$here/libexec/vpn-sub-edit"           "$root/usr/lib/esmien-vpn/vpn-sub-edit"
install -m 755 "$here/libexec/vpn-sub-update"         "$root/usr/lib/esmien-vpn/vpn-sub-update"
install -m 755 "$here/libexec/merge_profile.py"       "$root/usr/lib/esmien-vpn/merge_profile.py"
install -m 644 "$here/systemd/mihomo.service"         "$root/usr/lib/systemd/system/mihomo.service"
install -m 644 "$here/systemd/mihomo-update.service"  "$root/usr/lib/systemd/system/mihomo-update.service"
install -m 644 "$here/systemd/mihomo-update.timer"    "$root/usr/lib/systemd/system/mihomo-update.timer"
install -m 644 "$here/completions/vpn.bash"           "$root/usr/share/bash-completion/completions/vpn"
install -m 644 "$here/completions/_vpn"               "$root/usr/share/zsh/vendor-completions/_vpn"
install -m 644 "$here/README.md"                      "$root/usr/share/doc/$pkg/README.md"

size=$(du -sk "$root/usr" | cut -f1)
sed -e "s/@VERSION@/$version/" -e "s/@SIZE@/$size/" "$here/packaging/control.in" > "$root/DEBIAN/control"
install -m 755 "$here/packaging/postinst" "$root/DEBIAN/postinst"
install -m 755 "$here/packaging/prerm"    "$root/DEBIAN/prerm"
install -m 755 "$here/packaging/postrm"   "$root/DEBIAN/postrm"

(
    cd "$root"
    find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs md5sum > DEBIAN/md5sums
)

install -d "$here/dist"
dpkg-deb --root-owner-group --build "$root" "$here/dist/${pkg}_${version}_all.deb"
echo "готово: $here/dist/${pkg}_${version}_all.deb"
dpkg-deb --info "$here/dist/${pkg}_${version}_all.deb" | sed -n '1,12p'
