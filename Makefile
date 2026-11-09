VERSION ?= 1.0.0
PREFIX  ?= /usr/local

.PHONY: all check deb install uninstall clean

all: check deb

check:
	@bash -n bin/vpn && echo "bin/vpn: ok"
	@bash -n libexec/vpn-sub-edit && echo "vpn-sub-edit: ok"
	@bash -n libexec/vpn-sub-update && echo "vpn-sub-update: ok"
	@bash -n install.sh && bash -n uninstall.sh && bash -n packaging/build.sh
	@python3 -m py_compile libexec/merge_profile.py && echo "merge_profile.py: ok"
	@! grep -n '\\;' bin/vpn libexec/vpn-sub-edit libexec/vpn-sub-update && echo "нет экранированных ;: ok"

deb:
	@VERSION=$(VERSION) packaging/build.sh

install:
	@./install.sh

uninstall:
	@./uninstall.sh

clean:
	rm -rf build dist
