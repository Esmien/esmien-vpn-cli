#!/usr/bin/env python3
"""Дополняет clash.yaml из подписки до рабочего TUN-конфига mihomo.

Добавляет listen в dns-блок (нужен для dns-hijack) и tun-блок, если их нет.
Идемпотентен: повторный прогон уже готового конфига ничего не меняет.
"""
import sys

TUN_BLOCK = """
tun:
  enable: true
  stack: mixed
  device: esmien0
  mtu: 1400
  auto-route: true
  auto-detect-interface: true
  strict-route: true
  dns-hijack:
    - any:53
"""


def add_dns_listen(lines):
    """Вставляет listen: 0.0.0.0:1053 в первый dns-блок, если его там нет."""
    for i, line in enumerate(lines):
        if line.startswith("dns:"):
            j = i + 1
            while j < len(lines) and (lines[j].startswith("  ") or not lines[j].strip()):
                if lines[j].strip().startswith("listen:"):
                    return lines
                j += 1
            lines.insert(i + 1, "  listen: 0.0.0.0:1053\n")
            return lines
    return lines


def main(src_path, dst_path):
    with open(src_path, encoding="utf-8") as fh:
        text = fh.read()
    lines = text.splitlines(keepends=True)
    lines = add_dns_listen(lines)
    has_tun = any(line.startswith("tun:") for line in lines)
    out = "".join(lines).rstrip("\n") + "\n"
    if not has_tun:
        out = out + TUN_BLOCK
    with open(dst_path, "w", encoding="utf-8") as fh:
        fh.write(out)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: merge_profile.py <in.yaml> <out.yaml>")
    main(sys.argv[1], sys.argv[2])
