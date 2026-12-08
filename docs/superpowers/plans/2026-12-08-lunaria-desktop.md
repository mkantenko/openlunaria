# LunariaOS Desktop Session Implementation Plan

> **For agentic workers:** executed by Workflow agents (Sonnet), one task per agent, each followed by an independent verifier. Steps use checkbox (`- [ ]`) syntax.

**Goal:** A login-selectable "Lunaria" Wayland session: our own Smithay compositor + Quickshell desktop + eight QML app shells, matching the Figma.

**Architecture:** `lunaria-comp` (Rust, Smithay git) owns windows, input, rendering effects and Wayland protocols; it exposes a JSON-lines IPC socket. The Quickshell config `shell/` draws all desktop UI as layer surfaces and talks to the compositor over that socket. A shared QML module `Lunaria.Ui` (in `ui/`) holds design tokens and controls used by both the shell and the app shells in `apps/`.

**Tech Stack:** Rust 1.96, Smithay (git, pinned rev), calloop, xkbcommon, serde/toml, fontdue (titlebar text), zbus (logind); Quickshell 0.2.1; Qt 6.11 QML; C++/CMake for the tiny `lunaria-app` launcher.

**Spec:** `docs/superpowers/specs/2026-12-08-lunaria-desktop-design.md`

## Global Constraints

- Fedora 45, Intel UHD 620, one 1920×1080 eDP-1 output at scale 1. Must stay smooth on this GPU.
- No Hyprland, no other compositor's code at runtime. Implementing the `hyprland-toplevel-export-v1` *protocol* is required (Quickshell 0.2.1 captures windows only through it).
- No new system packages beyond what is installed: libseat, libinput, gbm, xkbcommon, systemd, libdisplay-info, EGL, libdrm, wayland, pixman, pam devel packages; `quickshell`, `xwayland-satellite`, `qt6-qtdeclarative-devel`, `qt6-qtbase-devel`, `cmake`, `gcc-c++`, `rsms-inter-fonts`, `grim`, `wlr-randr`, `wayland-utils`, `wpctl`, `playerctl`, `polkit-kde`, `xdg-desktop-portal-gtk`. No `brightnessctl`: set brightness via logind `org.freedesktop.login1.Session.SetBrightness("backlight","intel_backlight",N)`.
- Never use `sudo`. Root actions (installing `/usr/share/wayland-sessions/lunaria.desktop`) are done by the lead at the end, not by agents.
- Do not touch the running Plasma session's config, greetd, noctalia, or `plasmalogin`.
- Tests: only for new behaviour, fewest that pin it (owner rule). Rely on `cargo clippy --all-targets -- -D warnings` and `qmllint` over trivial tests. Visual checks via screenshots.
- Light theme only. Fonts: whatever the Figma uses (tokens task decides; Inter is installed), JetBrains Mono for Terminal.
- Commit only your own paths: `git add <your paths> && git commit -m "..."` (retry if `index.lock` exists). Never `git add -A`, never commit `target/`.
- Input defaults copied from the owner's Plasma: `layout = "us,ua"`, `options = "compose:rctrl"`, layout remembered per app_id, Meta+Space next layout, Meta+Alt+L last-used layout; touchpad natural scroll on, tap-to-click on, click method clickfinger.

## Review Focus

1. Quickshell crashing or being killed → compositor restarts it (max 5 restarts / 60 s) and apps keep running.
2. A client dying mid-animation or mid-grab (move/resize) → no panic, no stuck grab.
3. Output hotplug / lid / DPMS on udev backend → no panic; windows remain reachable on the remaining output.
4. Session lock: shell crash while locked must NOT unlock (ext-session-lock semantics: stay locked, show a fallback solid surface).
5. Alt+Tab with zero or one window, and switcher open while a window closes → no crash, sensible selection.

---

## Shared contracts (every task reads this)

### Repo layout and ownership

| Path | Owner task |
|---|---|
| `Cargo.toml` (workspace), `compositor/**`, `config/compositor.toml` | C1–C5 |
| `session/**`, `Makefile`, `README.md` | L (lead) |
| `assets/**`, `ui/Lunaria/Ui/Theme.qml` tokens, `docs/design-tokens.md` | D1 |
| `ui/**` (controls) | D2 |
| `shell/**` | S-tasks (each owns its subdir), S0 owns `shell/shell.qml` + `shell/services/**` |
| `apps/**` | A-tasks (each owns `apps/<name>/`), A0 owns `apps/launcher/` |
| `tools/preview/**` | D2 |

### IPC socket (compositor ⇄ shell)

- Path: `$XDG_RUNTIME_DIR/lunaria-$WAYLAND_DISPLAY.sock`; compositor exports `LUNARIA_SOCKET=<path>` to every child it spawns.
- Newline-delimited JSON. Requests are objects with `"cmd"`; each gets exactly one reply line `{"ok":true,...}` or `{"ok":false,"error":"..."}`.
- Requests:
  - `{"cmd":"subscribe"}` → `{"ok":true}` then an endless stream of event lines on that connection.
  - `{"cmd":"screenshot","path":"/abs/file.png"}` → writes the current output frame as PNG.
  - `{"cmd":"layout_get"}` → `{"ok":true,"index":0,"names":["us","ua"],"short":["EN","UK"]}`.
  - `{"cmd":"layout_set","index":1}`, `{"cmd":"layout_next"}`.
  - `{"cmd":"action","name":"<builtin>"}` where builtin ∈ `close|maximize|minimize|quit|reload_config`.
  - `{"cmd":"windows"}` → `{"ok":true,"windows":[{"id":u64,"app_id":str,"title":str,"focused":bool,"minimized":bool}]}` (debug/testing aid).
- Events (on subscribed connections):
  - `{"event":"layout","index":1}`
  - `{"event":"shell","name":"<action>"}` where action ∈ `launcher.toggle | switcher.next | switcher.prev | switcher.commit | switcher.cancel | notifications.toggle | controlcenter.toggle | power.show | lock`.
- CLI: `lunaria-comp msg '<json>'` sends one request and prints the reply (and streams for subscribe).

### Keybind config → actions

`config/compositor.toml` (shipped default, installed to `~/.config/lunaria/compositor.toml` on first run if missing). Bind values: `"shell:<action>"`, `"spawn:<shell command>"`, or a builtin (`close`, `maximize`, `minimize`, `layout_next`, `layout_last`, `quit`, `volume_up`, `volume_down`, `volume_mute`, `brightness_up`, `brightness_down`, `media_play_pause`, `media_next`, `media_prev`). Defaults: `Super` tap → `shell:launcher.toggle`; `Alt+Tab` → `shell:switcher.next` (Alt release → `switcher.commit`, Escape while held → `switcher.cancel`); `Alt+Shift+Tab` → `shell:switcher.prev`; `Super+L` → `shell:lock`; `Super+Up` → `maximize`; `Super+Down` → `minimize`; `Alt+F4` → `close`; `Super+N` → `shell:notifications.toggle`; `Super+A` → `shell:controlcenter.toggle`; `Ctrl+Alt+Delete` → `shell:power.show`; `Super+Return` → `spawn:konsole`; `Super+Shift+E` → `quit`; XF86 audio/brightness/media keys → the matching builtins (volume via `wpctl`, media via `playerctl`, brightness via logind D-Bus).

### Layer-shell namespaces (shell sets, compositor rules match)

| Namespace | Layer | Compositor treatment |
|---|---|---|
| `lunaria-wallpaper` | background | none |
| `lunaria-taskbar` | top, exclusive zone | blur + shadow, radius from `[layer_rules]` |
| `lunaria-popup` | top/overlay | blur + shadow (control centre, notification centre, launcher, volume OSD, notification popups, power options, window preview) |
| `lunaria-switcher` | overlay | blur + shadow |
| `lunaria-dim` | overlay | none (full-screen dimmer behind modal dialogs) |

Every blurred surface must be sized exactly to its visible card (no transparent margins); the compositor clips blur and draws shadows using the rule's `radius`. Default radii come from D1's tokens and are written into `config/compositor.toml` `[[layer_rule]]` entries by D1 (C-tasks create the schema with placeholder values `radius = 16`).

### Design tokens (D1 produces, everyone consumes)

`ui/Lunaria/Ui/Theme.qml` is a `pragma Singleton` QtObject exposing at least: `colors.{accent, accentText, windowBg, sidebarBg, surface, surfaceAlt, text, textMuted, divider, taskbarBg, taskbarText, panelBg, danger, success, warning}`; `radius.{window, card, control, pill, small}`; `space.{xs, s, m, l, xl}`; `font.{family, mono, sizeXs, sizeS, sizeM, sizeL, sizeXl, sizeClock}`; `shadow.{color, radius, offsetY}`; `motion.{fast, normal, slow}` (ms) and `motion.easing` (Easing.* enum). Names fixed; values from Figma.

### QML module & launching

- `ui/Lunaria/Ui/qmldir` → `module Lunaria.Ui`. Import path is the `ui/` dir: shell gets it via `QML_IMPORT_PATH`, apps via the launcher.
- `lunaria-app <name>` (C++ in `apps/launcher/`): sets `QGuiApplication::setDesktopFileName("lunaria-<name>")` (→ Wayland app_id), adds import path from `LUNARIA_UI_DIR` (default `~/.local/share/lunaria/ui`), loads `${LUNARIA_APPS_DIR:-~/.local/share/lunaria/apps}/<name>/Main.qml`. Each app ships `apps/<name>/lunaria-<name>.desktop` with `Exec=lunaria-app <name>` and `Icon=` pointing to its exported asset.
- Every shell component and app splits **content** (plain `Item`, previewable) from its **window wrapper** (PanelWindow / ApplicationWindow). `tools/preview/preview.sh <qml-file> <out.png> [w h]` renders any content Item offscreen (`QT_QPA_PLATFORM=offscreen qml`), used for visual checks against Figma screenshots.

### Dev run

`make dev` = build, then `lunaria-comp --nested` with env `LUNARIA_SHELL_CMD="qs -p $PWD/shell"` and `QML_IMPORT_PATH=$PWD/ui`, `LUNARIA_APPS_DIR=$PWD/apps`, `LUNARIA_UI_DIR=$PWD/ui`. The compositor spawns `$LUNARIA_SHELL_CMD` (default `qs -c lunaria`) and `xwayland-satellite`. Screenshots for verification: `lunaria-comp msg '{"cmd":"screenshot","path":"..."}'` with `LUNARIA_SOCKET` pointing at the nested instance (printed on startup).

---

## Compositor track (sequential: each task builds on the previous)

### Task C1: Core compositor, winit backend, floating WM, IPC

**Files:** `Cargo.toml` (workspace), `compositor/Cargo.toml`, `compositor/src/{main.rs, state.rs, config.rs, ipc.rs, spawn.rs, input/{mod.rs, keybinds.rs, layout.rs}, wm/{mod.rs, grabs.rs, placement.rs}, backend/{mod.rs, winit.rs}, handlers/*.rs}`, `config/compositor.toml`.

**Produces:** binary `lunaria-comp` with `--nested`, `msg <json>`; `Config` (serde) with `[input.keyboard] layout options`, `[input.touchpad] natural_scroll tap click_method`, `[[bind]] keys action`, `[animations] enabled speed`, `[blur] enabled passes`, `[border] enabled width`, `[[layer_rule]] namespace radius blur shadow`, `[[window_rule]] app_id blur opacity`, `[idle]`, `[[spawn]] command`; IPC server per contract; per-app keyboard layout memory; floating WM: centred/cascade placement clamped to usable area, focus/raise, move/resize grabs (xdg requests and Super+LMB/RMB drag), maximize (respects exclusive zones), fullscreen, minimize/restore with saved geometry; xdg-shell, xdg-decoration (prefer client-side), shm, dmabuf, viewporter, fractional-scale, presentation-time, cursor-shape, relative-pointer, pointer-constraints, xdg-activation, primary selection, data device, wlr/ext data control, idle-inhibit, ext-idle-notify, text-input/input-method, single-pixel-buffer; spawns `xwayland-satellite` (`DISPLAY` exported) and the shell command with restart policy (Review Focus 1); `[[spawn]]` autostart (defaults: `polkit-kde-authentication-agent-1` at `/usr/libexec/kf6/polkit-kde-authentication-agent-1`, `/usr/libexec/xdg-desktop-portal-gtk`).

- [ ] Pin Smithay to the current master rev (`0eee982`) as a git dependency; base structure on Smithay's `anvil`/`smallvil` (reference clone at `$SCRATCH/ref/smithay`).
- [ ] Tests (fewest): `placement::place_new_window` keeps windows inside the usable area for a 1920×1080 output minus a 64px bottom exclusive zone; `layout::PerAppLayouts` restores index per app_id; `keybinds::parse("Alt+Shift+Tab")` round-trip; config default file parses.
- [ ] `cargo clippy --all-targets -- -D warnings` clean; `cargo test` passes.
- [ ] Verify nested: run `lunaria-comp --nested` with `LUNARIA_SHELL_CMD=true`, launch `konsole` and `foot`/`gtk4-demo` if present (or `weston-terminal`), plus an X11 app (`xeyes` if present, else `xterm`); move/resize/maximize/minimize via IPC `action`; take an IPC screenshot; layout switching via IPC.
- [ ] Commit.

### Task C2: udev/DRM backend + session integration

**Files:** `compositor/src/backend/udev.rs` (+ helpers), `compositor/src/logind.rs`.

**Produces:** default (non-`--nested`) mode on real hardware: libseat session, DRM/KMS output via GBM + GLES, libinput input with the touchpad config, output hotplug, VT switching, DPMS on idle via ext-idle-notify timeouts from `[idle]`, `wlr-output-management` (so `wlr-randr` works), logind sleep delay inhibitor → emit `shell:lock` before suspend and wait up to 2 s for a session lock. Review Focus 3.

- [ ] Verify it builds and that `lunaria-comp` without `--nested` exits with a clear error when no seat is available (running from inside Plasma); full hardware verification is done by the lead from a TTY at the end — document the exact command in the commit message.
- [ ] clippy clean, commit.

### Task C3: Shell-facing protocols

**Files:** `compositor/src/protocols/{wlr_foreign_toplevel.rs, hyprland_toplevel_export.rs, output_management.rs (if not C2)}`, `compositor/src/handlers/{layer_shell.rs, session_lock.rs}`.

**Produces:** `wlr-layer-shell` (layers, exclusive zones feeding WM usable area, keyboard interactivity incl. exclusive for launcher), `ext-session-lock-v1` (Review Focus 4: if the lock client dies, keep rendering a solid `#0b1220` surface and keep input blocked until a new lock client locks), `zwlr_foreign_toplevel_management_v1` v3 (state, title, app_id, activate, minimize/unminimize, maximize, close, `set_rectangle` stored per window for minimize animation), `ext-foreign-toplevel-list-v1`, `hyprland_toplevel_export_v1` (capture_toplevel_with_wlr_toplevel_handle, shm + dmabuf copy of the window's current content), `ext-image-copy-capture` + `ext-output-image-capture-source` (so `grim` works). Use `wayland-protocols-wlr` and generate the hyprland protocol from its XML with `wayland-scanner` macros.

- [ ] Verify nested with `qs` test configs in `$SCRATCH`: a layer panel with exclusive zone shrinks maximized windows; a `ToplevelManager` list shows apps, activate/minimize work; a `ScreencopyView` of a toplevel shows live content; `WlSessionLock` locks and unlocks; `grim` screenshot works against the nested display.
- [ ] Commit.

### Task C4: Window visuals — rounded corners, shadows, SSD titlebars, border, animations

**Files:** `compositor/src/render/{mod.rs, rounded.rs, shadow.rs, ssd.rs, border.rs, shaders/*.frag}`, `compositor/src/wm/animations.rs`.

**Produces:** GLES custom shaders: rounded-corner clipping of window content at window geometry (radius from `Theme.radius.window`, configurable `[decoration] radius`), soft shadow (from tokens), server-side titlebar for clients that request SSD (height/colors/buttons per Figma window controls, title text via fontdue + Inter; click min/max/close; drag to move; double-click maximize), optional focused-window accent border (`[border]`, default off). Animations (configurable, `enabled=false` instantly completes): open (scale 0.9→1 + fade), close (snapshot texture, reverse), minimize/restore toward the foreign-toplevel rectangle (fallback bottom centre), maximize geometry tween; layer surfaces fade in. Review Focus 2.

- [ ] Verify by nested IPC screenshots compared with Figma desktop screenshots in `$SCRATCH/shots/`; measure frame time with animations (log if >16 ms).
- [ ] Commit.

### Task C5: Blur

**Files:** `compositor/src/render/blur.rs`, shaders.

**Produces:** dual-Kawase background blur at ½–¼ resolution, cached when nothing underneath changed, behind layer surfaces matching `[[layer_rule]] blur=true` and windows matching `[[window_rule]] blur=true` (default rule: `app_id = "lunaria-terminal"`), clipped to the rule radius. `[blur] enabled=false` disables it entirely.

- [ ] Verify nested screenshots show blur behind a test `lunaria-popup` layer; log frame times on the UHD 620 (target ≤ 8 ms render with blur in nested).
- [ ] Commit.

## Design track

### Task D1: Tokens and assets from Figma

**Files:** `assets/{icons/apps/*.svg|png, icons/system/*.svg, logos/*, wallpapers/*}`, `ui/Lunaria/Ui/Theme.qml`, `ui/Lunaria/Ui/qmldir` (initial), `docs/design-tokens.md`, `config/compositor.toml` `[[layer_rule]]` radii + `[decoration]` values (only those keys).

- [ ] Use the Figma MCP (file `zzlV3Y71DCsapKzcppOEkP`, existing session id provided in prompt): find layered frames (page `395:1031` "Old concepts" and the `395:439` assets section) for exact fonts, colours, radii, spacing, shadow; fall back to pixel-measuring screenshots of flattened frames. Export app icons (Files, Music, Calculator, Photos, Settings, Notes, Clock, Terminal, Weather, launcher logo), system icons (wifi, volume, battery, bluetooth, DND, power, etc.), the Lunaria logo, and the light default wallpaper (+ the other wallpapers) at ≥2× for raster.
- [ ] `docs/design-tokens.md` records every value with the Figma node it came from.
- [ ] Commit.

### Task D2: `Lunaria.Ui` controls + preview tool

**Files:** `ui/Lunaria/Ui/{qmldir, Theme.qml (consume only), LButton.qml, LIconButton.qml, LToggle.qml, LSlider.qml, LCard.qml, LSidebar.qml, LSidebarItem.qml, LSearchField.qml, LWindowControls.qml, LDialog.qml, LIcon.qml, LTabBar.qml, LPill.qml, LListItem.qml, AppWindowFrame.qml}`, `tools/preview/{preview.sh, Preview.qml}`.

**Produces:** controls named above with Figma styling. `AppWindowFrame` is the frameless app window chrome (rounded, sidebar slot, title, `LWindowControls`, move via `startSystemMove`, edge resize via `startSystemResize`), used by every app shell as `ApplicationWindow { AppWindowFrame { title; sidebar: ...; content: ... } }`. `preview.sh` renders a QML file offscreen to PNG with `-I ui`.

- [ ] `qmllint` clean (with `-I ui`); a gallery preview PNG of all controls; commit.

### Shell tasks (parallel after D2; each owns its subdir)

All use Quickshell 0.2.1 APIs, `Lunaria.Ui`, the namespaces table, and split Content/Window.

- **S0 `shell/shell.qml`, `shell/services/`:** root `ShellRoot` with all components; singletons `Compositor.qml` (Quickshell.Io `Socket` to `LUNARIA_SOCKET`, subscribe, exposes `layoutIndex`, `layoutShort`, signals per shell action, `send(obj)`), `Apps.qml` (DesktopEntries search + launch), `Pins.qml` (pinned app ids in `~/.config/lunaria/pins.json`, default `["lunaria-files","lunaria-music","lunaria-calculator","org.kde.gwenview","lunaria-settings"]`), `Audio.qml` (Pipewire default sink), `Battery.qml` (UPower), `Clock.qml` (SystemClock), `Brightness.qml` (sysfs read + logind busctl write), `Notifs.qml` (NotificationServer + history + DND). Wallpaper (`lunaria-wallpaper`, default asset).
- **S1 `shell/taskbar/`:** Figma taskbar: launcher button, divider, pinned+running apps via `ToplevelManager` with the three icon states (frames in `136:205`), click = launch/activate/minimize, `setRectangle` per icon, hover → `WindowPreview` (live `ScreencopyView`, `lunaria-popup`), right side: activities pills (media via Mpris with expandable mini player, DND, recording/timer placeholders), layout indicator (EN/UK, click → `layout_next`), wifi, volume, battery %, date/time; clicking status area toggles control centre, clicking clock toggles notification centre.
- **S2 `shell/launcher/`:** "Index" launcher per Figma (`136:205`): search + app grid, keyboard navigation, exclusive keyboard focus, closes on launch/Escape/click outside.
- **S3 `shell/controlcenter/` + `shell/osd/`:** control centre per Figma (`270:6`): wifi (Quickshell.Networking), bluetooth (Quickshell.Bluetooth), DND, volume + brightness sliders, other tiles disabled; volume OSD per Figma "Volume" (`136:205`) on sink volume change.
- **S4 `shell/notifications/`:** popups + notification centre per Figma (`270:6`), empty state, clear all, DND respected, actions + images.
- **S5 `shell/switcher/` + `shell/power/`:** Alt+Tab switcher per Figma "App Switcher" with live thumbnails (`ScreencopyView`), MRU order from focus history, handles 0/1 windows (Review Focus 5); power options dialog per Figma (`270:6`) with `lunaria-dim` backdrop: shut down / restart / log out (`action quit`) / lock, confirmation step.
- **S6 `shell/lock/`:** `WlSessionLock` lock screen per Figma "Logon" (`136:205`): big clock + date, wallpaper, avatar (`~/.face` fallback to initial), password field via `Quickshell.Services.Pam`, error shake, idle lock via `IdleMonitor` (5 min default), handles `lock` action.

Each S-task: qmllint clean; preview PNGs of content compared with Figma screenshots; commit its subdir.

### App shell tasks (parallel after D2)

- **A0 `apps/launcher/`:** CMake C++ `lunaria-app` per contract. Build + run `lunaria-app calculator` against nested compositor and confirm app_id via `lunaria-comp msg '{"cmd":"windows"}'`.
- **A1 files + notes, A2 calculator + clock, A3 terminal + music, A4 settings + weather:** each `apps/<name>/Main.qml` (ApplicationWindow + AppWindowFrame) + `Content.qml` + `.desktop`, matching Figma frames (`248:10` for Files/Notes/Calculator/Clock/Terminal; `136:205` for Settings/Music/Weather). Static sample content; interactive affordances (tabs, sidebar selection, button press states) work visually. Terminal: translucent bg, JetBrains Mono, static prompt `user@lunaria:/home/$`. Preview PNG vs Figma; qmllint; commit.

## Integration (lead + verifiers)

- [ ] L1: `Makefile` targets `build`, `dev`, `install` (user-level: `~/.local/bin/{lunaria-comp,lunaria-app,lunaria-session}`, `~/.local/share/lunaria/{ui,apps,assets,shell}`, `~/.config/quickshell/lunaria` → shell, `~/.local/share/applications/lunaria-*.desktop`, `~/.config/lunaria/compositor.toml` if absent), `session/lunaria-session` (imports env into systemd/dbus, starts `lunaria-session.target` bound to `graphical-session.target`, execs `lunaria-comp`), `session/lunaria.desktop`, `session/lunaria-session.target`.
- [ ] L2: end-to-end nested run with the real shell + apps; fix integration bugs; screenshot every Figma reference screen and compare.
- [ ] L3: adversarial review of the whole branch (Review Focus items first); fix confirmed findings.
- [ ] L4: lead installs session file with one `pkexec`, verifies from a TTY if possible, and reports.
