PREFIX_BIN  ?= $(HOME)/.local/bin
SHARE       ?= $(HOME)/.local/share/lunaria
APPS_DIR    ?= $(HOME)/.local/share/applications
ICONS_DIR   ?= $(HOME)/.local/share/icons/hicolor/256x256/apps
CONF_DIR    ?= $(HOME)/.config/lunaria
SYSTEMD_DIR ?= $(HOME)/.config/systemd/user
# The Blood toolchain, pinned in blood/workspace.blood (https://blood-lang.org).
BLOOD       ?= $(or $(shell command -v blood),$(HOME)/.blood/bin/blood)
APP_NAMES   := files notes calculator clock terminal settings music weather

.PHONY: all build compositor shell apps blood-defaults blood-protocol dev lint install install-session uninstall

all: build

build: compositor shell apps

compositor: blood/compositor/defaults.blood
	mkdir -p blood/build
	cd blood && $(BLOOD) build compositor --release -o build/lunaria-comp

shell:
	mkdir -p blood/build
	cd blood && $(BLOOD) build bloodshell --release -o build/bloodshell

# Every app is a program of its own: lunaria-files, lunaria-notes..
apps:
	mkdir -p blood/build
	cd blood && for a in $(APP_NAMES); do $(BLOOD) build apps/$$a --release -o build/lunaria-$$a || exit 1; done

# The configuration file is built into the compositor for the first start.
blood-defaults: blood/compositor/defaults.blood
blood/compositor/defaults.blood: config/compositor.toml
	{ printf '%s\n' '/// Generated from config/compositor.toml by `make blood-defaults`; edit that file instead.' \
	  'namespace lunaria' ''; printf 'pub const DEFAULT_CONFIG: str = r##"'; cat $<; echo '"##'; } > $@

# Run after changing blood/compositor/protocols or the scanner.
blood-protocol:
	mkdir -p blood/build
	cd blood && $(BLOOD) build scanner -o build/scanner && \
	build/scanner compositor/protocols/*.xml > build/protocol.blood && mv build/protocol.blood compositor/protocol.blood && \
	build/scanner --consts kit compositor/protocols/*.xml > build/protocol.blood && mv build/protocol.blood kit/protocol.blood

# Run nested inside the current Wayland session, using the repo's files directly.
dev: build
	LUNARIA_SHELL_CMD="exec $(CURDIR)/blood/build/bloodshell" \
	LUNARIA_ASSETS_DIR="$(CURDIR)/assets" \
	LUNARIA_PAM_DIR="$(CURDIR)/session/pam" \
	PATH="$(CURDIR)/blood/build:$(PATH)" \
	blood/build/lunaria-comp --nested

lint:
	cd blood && $(BLOOD) check && $(BLOOD) lint

install: build
	install -Dm755 blood/build/lunaria-comp $(PREFIX_BIN)/lunaria-comp
	install -Dm755 blood/build/bloodshell $(PREFIX_BIN)/bloodshell
	for a in $(APP_NAMES); do install -Dm755 blood/build/lunaria-$$a $(PREFIX_BIN)/lunaria-$$a; done
	install -Dm755 session/lunaria-session $(PREFIX_BIN)/lunaria-session
	install -Dm755 session/lunaria-session-start $(PREFIX_BIN)/lunaria-session-start
	install -Dm644 session/lunaria-session.target $(SYSTEMD_DIR)/lunaria-session.target
	rm -rf $(SHARE)/ui $(SHARE)/shell $(SHARE)/apps $(SHARE)/assets
	mkdir -p $(SHARE)
	cp -r assets $(SHARE)/
	install -Dm644 session/pam/lunaria-lock $(SHARE)/pam/lunaria-lock
	mkdir -p $(HOME)/.local/share/fonts/lunaria
	cp assets/fonts/*.ttf $(HOME)/.local/share/fonts/lunaria/
	fc-cache -f $(HOME)/.local/share/fonts >/dev/null || true
	mkdir -p $(APPS_DIR)
	for a in $(APP_NAMES); do install -m644 apps/$$a/lunaria-$$a.desktop $(APPS_DIR)/; done
	for a in $(APP_NAMES); do install -Dm644 assets/icons/apps/$$a.png $(ICONS_DIR)/lunaria-$$a.png; done
	mkdir -p $(CONF_DIR)
	test -e $(CONF_DIR)/compositor.toml || install -m644 config/compositor.toml $(CONF_DIR)/compositor.toml
	systemctl --user daemon-reload || true

# Needs root: makes "Lunaria" appear on the login screen.
install-session:
	pkexec sh -c 'install -Dm755 "$(CURDIR)/session/lunaria-session" /usr/local/bin/lunaria-session && install -Dm644 "$(CURDIR)/session/lunaria.desktop" /usr/share/wayland-sessions/lunaria.desktop'

uninstall:
	rm -f $(PREFIX_BIN)/lunaria-comp $(PREFIX_BIN)/bloodshell $(PREFIX_BIN)/lunaria-session $(PREFIX_BIN)/lunaria-session-start
	rm -f $(SYSTEMD_DIR)/lunaria-session.target
	for a in $(APP_NAMES); do rm -f $(PREFIX_BIN)/lunaria-$$a $(APPS_DIR)/lunaria-$$a.desktop $(ICONS_DIR)/lunaria-$$a.png; done
	rm -rf $(SHARE)
