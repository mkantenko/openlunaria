PREFIX_BIN  ?= $(HOME)/.local/bin
SHARE       ?= $(HOME)/.local/share/sprout
LEGACY_SHARE ?= $(dir $(SHARE))lunaria
FONTS_DIR   ?= $(HOME)/.local/share/fonts
APPS_DIR    ?= $(HOME)/.local/share/applications
ICONS_DIR   ?= $(HOME)/.local/share/icons/hicolor/256x256/apps
CONF_DIR    ?= $(HOME)/.config/sprout
SYSTEMD_DIR ?= $(HOME)/.config/systemd/user
# The Blood toolchain, pinned in blood/workspace.blood (https://blood-lang.org).
BLOOD       ?= $(or $(shell command -v blood),$(HOME)/.blood/bin/blood)
APP_NAMES   := files notes calculator clock terminal settings music weather

.PHONY: all build compositor shell apps blood-defaults blood-protocol dev lint install install-session uninstall

all: build

build: compositor shell apps

compositor: blood/compositor/defaults.blood
	mkdir -p blood/build
	cd blood && $(BLOOD) build compositor --release -o build/sprout-comp

shell:
	mkdir -p blood/build
	cd blood && $(BLOOD) build bloodshell --release -o build/bloodshell

# Every app is a program of its own: sprout-files, sprout-notes..
apps:
	mkdir -p blood/build
	cd blood && for a in $(APP_NAMES); do $(BLOOD) build apps/$$a --release -o build/sprout-$$a || exit 1; done

# The configuration file is built into the compositor for the first start.
blood-defaults: blood/compositor/defaults.blood
blood/compositor/defaults.blood: config/compositor.toml
	{ printf '%s\n' '/// Generated from config/compositor.toml by `make blood-defaults`; edit that file instead.' \
	  'namespace sprout' ''; printf 'pub const DEFAULT_CONFIG: str = r##"'; cat $<; echo '"##'; } > $@

# Run after changing blood/compositor/protocols or the scanner.
blood-protocol:
	mkdir -p blood/build
	cd blood && $(BLOOD) build scanner -o build/scanner && \
	build/scanner compositor/protocols/*.xml > build/protocol.blood && mv build/protocol.blood compositor/protocol.blood && \
	build/scanner --consts kit compositor/protocols/*.xml > build/protocol.blood && mv build/protocol.blood kit/protocol.blood

# Run nested inside the current Wayland session, using the repo's files directly.
dev: build
	SPROUT_SHELL_CMD="exec $(CURDIR)/blood/build/bloodshell" \
	SPROUT_ASSETS_DIR="$(CURDIR)/assets" \
	SPROUT_PAM_DIR="$(CURDIR)/session/pam" \
	PATH="$(CURDIR)/blood/build:$(PATH)" \
	blood/build/sprout-comp --nested

lint:
	cd blood && $(BLOOD) check && $(BLOOD) lint

install: build
	blood/build/sprout-comp --migrate "$(CONF_DIR)" "$(SHARE)"
	install -Dm755 blood/build/sprout-comp $(PREFIX_BIN)/sprout-comp
	install -Dm755 blood/build/bloodshell $(PREFIX_BIN)/bloodshell
	for a in $(APP_NAMES); do install -Dm755 blood/build/sprout-$$a $(PREFIX_BIN)/sprout-$$a; done
	install -Dm755 session/sprout-session $(PREFIX_BIN)/sprout-session
	install -Dm755 session/sprout-session-start $(PREFIX_BIN)/sprout-session-start
	install -Dm644 session/sprout-session.target $(SYSTEMD_DIR)/sprout-session.target
	rm -rf $(SHARE)/ui $(SHARE)/shell $(SHARE)/apps $(SHARE)/assets
	mkdir -p $(SHARE)
	cp -r assets $(SHARE)/
	install -Dm644 session/pam/sprout-lock $(SHARE)/pam/sprout-lock
	mkdir -p $(FONTS_DIR)/sprout
	cp assets/fonts/*.ttf $(FONTS_DIR)/sprout/
	fc-cache -f $(FONTS_DIR) >/dev/null || true
	mkdir -p $(APPS_DIR)
	for a in $(APP_NAMES); do install -m644 apps/$$a/sprout-$$a.desktop $(APPS_DIR)/; done
	for a in $(APP_NAMES); do install -Dm644 assets/icons/apps/$$a.png $(ICONS_DIR)/sprout-$$a.png; done
	mkdir -p $(CONF_DIR)
	test -e $(CONF_DIR)/compositor.toml || install -m644 config/compositor.toml $(CONF_DIR)/compositor.toml
	systemctl --user daemon-reload || true

# Needs root: makes "Sprout" appear on the login screen.
install-session:
	pkexec sh -c 'install -Dm755 "$(CURDIR)/session/sprout-session" /usr/local/bin/sprout-session && install -Dm644 "$(CURDIR)/session/sprout.desktop" /usr/share/wayland-sessions/sprout.desktop'

# Both installations share their data folders with user files such as notes.
uninstall:
	rm -f $(PREFIX_BIN)/bloodshell
	for name in sprout lunaria; do \
		rm -f $(PREFIX_BIN)/$$name-comp $(PREFIX_BIN)/$$name-session $(PREFIX_BIN)/$$name-session-start $(SYSTEMD_DIR)/$$name-session.target; \
		for a in $(APP_NAMES); do rm -f $(PREFIX_BIN)/$$name-$$a $(APPS_DIR)/$$name-$$a.desktop $(ICONS_DIR)/$$name-$$a.png; done; \
		for f in assets/fonts/*.ttf; do rm -f $(FONTS_DIR)/$$name/$${f##*/}; done; \
		rmdir --ignore-fail-on-non-empty $(FONTS_DIR)/$$name 2>/dev/null || true; \
	done
	for dir in "$(SHARE)" "$(LEGACY_SHARE)"; do \
		test -n "$$dir" || continue; \
		rm -rf "$$dir/assets"; \
		rm -f "$$dir/pam/sprout-lock" "$$dir/pam/lunaria-lock"; \
		rmdir "$$dir/pam" "$$dir" 2>/dev/null || true; \
	done
