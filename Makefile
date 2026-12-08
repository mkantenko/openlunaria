PREFIX_BIN  ?= $(HOME)/.local/bin
SHARE       ?= $(HOME)/.local/share/lunaria
APPS_DIR    ?= $(HOME)/.local/share/applications
CONF_DIR    ?= $(HOME)/.config/lunaria
QS_CONF     ?= $(HOME)/.config/quickshell/lunaria
SYSTEMD_DIR ?= $(HOME)/.config/systemd/user
APP_NAMES   := files notes calculator clock terminal settings music weather

.PHONY: all build compositor launcher dev lint install install-session uninstall

all: build

build: compositor launcher

compositor:
	cargo build --release -p lunaria-comp

launcher:
	cmake -S apps/launcher -B apps/launcher/build -DCMAKE_BUILD_TYPE=Release
	cmake --build apps/launcher/build

# Run nested inside the current Wayland session, using the repo's QML directly.
dev: build
	LUNARIA_SHELL_CMD="qs -p $(CURDIR)/shell" \
	QML_IMPORT_PATH="$(CURDIR)/ui" \
	LUNARIA_UI_DIR="$(CURDIR)/ui" \
	LUNARIA_APPS_DIR="$(CURDIR)/apps" \
	PATH="$(CURDIR)/apps/launcher/build:$(CURDIR)/target/release:$(PATH)" \
	target/release/lunaria-comp --nested

lint:
	cargo clippy --all-targets -- -D warnings
	find ui shell apps -name '*.qml' -print0 | xargs -0 qmllint -I ui

install: build
	install -Dm755 target/release/lunaria-comp $(PREFIX_BIN)/lunaria-comp
	install -Dm755 apps/launcher/build/lunaria-app $(PREFIX_BIN)/lunaria-app
	install -Dm755 session/lunaria-session $(PREFIX_BIN)/lunaria-session
	install -Dm755 session/lunaria-session-start $(PREFIX_BIN)/lunaria-session-start
	install -Dm644 session/lunaria-session.target $(SYSTEMD_DIR)/lunaria-session.target
	rm -rf $(SHARE)/ui $(SHARE)/shell $(SHARE)/apps $(SHARE)/assets
	mkdir -p $(SHARE)
	cp -r ui shell assets $(SHARE)/
	mkdir -p $(SHARE)/apps
	for a in $(APP_NAMES); do cp -r apps/$$a $(SHARE)/apps/; done
	mkdir -p $(HOME)/.local/share/fonts/lunaria
	cp assets/fonts/*.ttf $(HOME)/.local/share/fonts/lunaria/
	fc-cache -f $(HOME)/.local/share/fonts >/dev/null || true
	mkdir -p $(APPS_DIR) $(dir $(QS_CONF))
	for a in $(APP_NAMES); do install -m644 apps/$$a/lunaria-$$a.desktop $(APPS_DIR)/; done
	ln -sfn $(SHARE)/shell $(QS_CONF)
	mkdir -p $(CONF_DIR)
	test -e $(CONF_DIR)/compositor.toml || install -m644 config/compositor.toml $(CONF_DIR)/compositor.toml
	systemctl --user daemon-reload || true

# Needs root: makes "Lunaria" appear on the login screen.
install-session:
	pkexec sh -c 'install -Dm755 "$(CURDIR)/session/lunaria-session" /usr/local/bin/lunaria-session && install -Dm644 "$(CURDIR)/session/lunaria.desktop" /usr/share/wayland-sessions/lunaria.desktop'

uninstall:
	rm -f $(PREFIX_BIN)/lunaria-comp $(PREFIX_BIN)/lunaria-app $(PREFIX_BIN)/lunaria-session $(PREFIX_BIN)/lunaria-session-start
	rm -f $(SYSTEMD_DIR)/lunaria-session.target $(QS_CONF)
	for a in $(APP_NAMES); do rm -f $(APPS_DIR)/lunaria-$$a.desktop; done
	rm -rf $(SHARE)
