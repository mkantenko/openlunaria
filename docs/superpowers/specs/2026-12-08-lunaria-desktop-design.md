# LunariaOS desktop session — design

Date: 2026-12-08
Status: draft, awaiting approval

## Intent

Turn the LunariaOS concept in Figma into a desktop session the owner can pick at
their login screen and use every day. The whole stack is ours: a custom Wayland
compositor written in Rust on Smithay, and a desktop interface written in
Quickshell (QML). Hyprland, or any other existing compositor, is explicitly ruled out.

The apps designed in Figma (Files, Notes, Calculator, Clock, Terminal, Settings,
Music, Weather) are built only as **shells**: real windows with the designed
layout and Lunaria styling, but no working features yet. Everyday work in the
session happens in the owner's existing apps (Firefox, Konsole, etc.), so the
compositor must handle ordinary Wayland and X11 apps well.

## Source design

Figma file `zzlV3Y71DCsapKzcppOEkP` ("A COPY OF SOMETHING (Copy) (Copy)").
Read it through the Figma MCP server (a session already exists for this task).

| What | Node |
|---|---|
| Main page "Lunaria" | `0:1` |
| Finished app designs (Files, Notes, Calculator, Clock, Terminal) | section `248:10` |
| System UI (Settings, Music, Window Preview, Weather, Index/launcher, Volume, App Switcher, Logon, User Change) | section `136:205` |
| More system UI (Control center, Notification, Activities, Power Options, Custom Border, Software Update, Screen Capture, Splash, Compact Mode, Flatpak installer) | section `270:6` |
| Assets: icon sets, logos, wallpapers (light/dark/colour variants) | section `395:439` |
| Taskbar app icons with real layers | `253:46` (page "Old concepts", `395:1031`) |

Each feature in Figma has a status badge: READY, IMPLEMENTED or WIP. READY and
IMPLEMENTED frames are the reference for v1. WIP frames (Settings, Weather, Screen
Capture) are only a loose guide.

Facts about the file that affect the build:
- There are **no Figma variables or styles**. Colours, radii, spacing and type
  have to be measured from the layers, or from screenshots where the frames are
  flattened. Most "cool ass desktop" frames under `248:10` and `136:205` come back
  from the API with no child layers, so they are effectively images.
- The terminal font is specified as **JetBrains Mono** (note in `248:10`).
- There are light and dark variants of several screens. v1 ships **light only**
  (see Calls made).

## Goals

1. A "Lunaria" session appears in the existing login screen (Plasma Login) and
   starts our compositor with the Quickshell desktop on top.
2. Ordinary apps work as floating windows: Wayland apps, X11 apps, GTK, Qt,
   Electron, and Firefox.
3. The desktop looks like the Figma: wallpaper, bottom taskbar, rounded windows
   with soft shadows, blur behind translucent surfaces, smooth open, close and
   minimize animations.
4. The system interface is functional wherever Quickshell can read real data:
   audio (PipeWire), battery (UPower), notifications (as the notification
   server), media (MPRIS), network, Bluetooth, and the clock.
5. App shells for Files, Notes, Calculator, Clock, Terminal, Settings, Music and
   Weather open as real windows from the taskbar and launcher.
6. It can be developed and tested nested inside the owner's current Plasma
   session, without logging out.

## Non-goals (v1)

- A Lunaria login greeter. Plasma Login stays the display manager. greetd and
  `noctalia-greeter` are installed but disabled; leave them alone.
- Flatpak installer, Software Update, Screen Capture, Splash screen, Compact
  Mode, User Change.
- Working app features. The shells may hold fake sample content that matches
  the Figma.
- Polished multi-monitor support. It must not crash on hotplug and should
  extend the desktop sensibly, but per-output taskbars and arrangement UI come later.
- Workspaces or virtual desktops. The Figma doesn't show any.
- Tiling.
- Screen sharing and screencast portals.
- Dark theme (tokens must allow it later).
- Packaging (RPM or COPR).

## Anti-goals

The build fails even if it technically works if:
- It looks like a reskinned existing desktop rather than the Figma.
- The session is unstable enough that the owner can't use it for real work,
  for example if a shell crash takes the compositor down or a compositor crash
  loses all apps without the session recovering to the login screen cleanly.
- It's sluggish on the owner's laptop. Blur and animations must not make
  interaction noticeably laggy on the Intel UHD 620.
- It breaks the owner's existing Plasma session or login setup.

## Constraints

- **Machine:** Fedora 45, kernel 7.3, Intel UHD Graphics 620 (WhiskeyLake),
  one 1920×1080 internal display (`eDP-1`), 8 cores, 32 GB RAM. Current session
  is KDE Plasma (Wayland). Login manager is `plasmalogin.service`.
- **Owner's input setup (from their Plasma config), to carry over as defaults:**
  keyboard layouts `us,ua`, remembered **per application** (Plasma
  `SwitchMode=WinClass`). Meta+Space switches to the next layout,
  Meta+Alt+L to the last-used one, and `compose:rctrl` is set. Touchpad has
  natural scrolling on and click method "click finger". Display scale is 1.
- **Toolchain:** Rust 1.96 via rustup (`~/.cargo/bin`). Qt 6.11 installed.
- **Packages:** `quickshell` 0.2.1 (git 2026-02-09) and `xwayland-satellite`
  0.8.3 are in Fedora's own repos. Build dependencies (libseat, libinput, gbm,
  xkbcommon, libdisplay-info, systemd devel packages) are not installed yet.
- **Privileges:** use `pkexec` for anything needing root, never `sudo`. Root is
  only needed to install the session `.desktop` file and system packages.
- **Repo:** `openlunaria`, currently only a README and `assets/icon.svg`.
- **Tests (owner's rule):** write tests only for new functionality, and only the
  fewest that pin it. Prefer type safety and linting (`clippy -D warnings`,
  `qmllint`) over tests of what types or lints can enforce. Visual checks are
  done by screenshot in nested mode.

## Approaches considered

1. **Own compositor in Rust on Smithay + Quickshell** — chosen. Full control
   over window look (rounded corners, shadows, blur, animations) and behaviour.
   Smithay already provides most protocols the shell needs (it powers niri and
   cosmic-comp). Cost: the compositor is the largest part of the project, and
   blur is custom renderer work.
2. **Own compositor in C on wlroots + Quickshell.** Mature, well documented,
   but rendering is more basic, so rounded corners, blur and shadows need more
   custom renderer work. Not chosen.
3. **Existing floating compositor (Wayfire/labwc) + our Quickshell interface.**
   Fastest path to a usable session, but the window look is capped by that
   compositor, and the owner wants it entirely from scratch. Not chosen.

Earlier, the owner also rejected Hyprland as the compositor, AGS/Astal (GTK +
TypeScript) as the shell toolkit, and a restyled KDE Plasma.

## Architecture

```
Plasma Login ──► lunaria-session (script)
                    └─► lunaria-comp  (Rust, Smithay; DRM/KMS + libseat + libinput)
                           ├─► xwayland-satellite      (X11 apps)
                           ├─► quickshell -c lunaria   (taskbar, launcher, popups, lock…)
                           └─► app shells on demand    (QML windows, one process each)
```

### Repo layout (proposed)

```
compositor/            Rust crate `lunaria-comp`
shell/                 Quickshell config `lunaria` (shell.qml + components)
ui/                    QML module `Lunaria.Ui`: theme tokens + shared controls,
                       used by both shell/ and apps/
apps/<name>/           one QML app shell per app + .desktop file
assets/                icons, wallpapers, logos exported from Figma
session/               lunaria-session script, lunaria.desktop, systemd user units
docs/
```

### Compositor (`lunaria-comp`)

**Backends**
- `udev`: DRM/KMS on real hardware through libseat, with libinput input. This
  is what the session uses.
- `winit`: runs as a window inside another Wayland session for development.

**Window management**: floating, stacking.
- New windows are centred or cascaded, sized to the client's preference.
- Move and resize by dragging (super+drag anywhere, or the title/edges via
  `xdg_toplevel.move/resize`). Maximize leaves the taskbar's exclusive zone
  free. Fullscreen covers everything. Minimize hides the window; restoring
  brings it back to its previous geometry.
- Click-to-focus, raise on focus. Popups, dialogs and transient parents behave
  correctly.
- **Decorations:** client-side by default. When a client requires server-side
  decorations (many Qt/KDE apps, most X11 apps), the compositor draws a
  Lunaria titlebar: title, plus minimize/maximize/close styled like the Figma
  window controls.
- Every window gets rounded corners (content clipped by shader) and a soft
  drop shadow, using the radius and shadow measured from Figma.
- **Custom Border** (READY in Figma, `270:6`): an optional accent-coloured
  border around the focused window, off by default and switchable in config.

**Animations**: window open and close (scale + fade), minimize and restore
(shrink and fade toward the window's taskbar icon when the shell reports its
rectangle via `set_rectangle`; otherwise toward the bottom centre),
maximize and restore (geometry tween), layer-surface fade-in.
Durations and curves are configurable, with an "animations off" switch.

**Blur**: a dual-Kawase-style background blur rendered at reduced
resolution, behind:
- layer surfaces whose namespace starts with `lunaria-` (the shell sets these), and
- windows matched by a config rule (e.g. by app-id, for the Terminal shell).
Global on/off switch in config. Must stay smooth on the UHD 620.

**Protocols** (at least):
- core: `xdg-shell`, `xdg-decoration`, `wl_data_device`, primary selection,
  `viewporter`, `fractional-scale`, `linux-dmabuf`, `presentation-time`,
  `cursor-shape`, `relative-pointer`, `pointer-constraints`, `xdg-activation`,
  `idle-inhibit`, `ext-idle-notify`, `text-input`/`input-method` where Smithay
  makes it cheap.
- for the shell: `wlr-layer-shell`, `ext-session-lock-v1`,
  `wlr-foreign-toplevel-management` and `ext-foreign-toplevel-list` (taskbar
  window list, activate/minimize/close), and screen/window capture for live
  thumbnails in the app switcher and window previews. Implement whichever
  capture protocols Quickshell 0.2.1's `ScreencopyView` actually uses for
  output and toplevel capture (check its source; likely `ext-image-copy-capture`
  with foreign-toplevel image sources, and/or `wlr-screencopy`).
- `wlr-output-management`, so standard tools (`wlr-randr`, `kanshi`) can
  configure displays until a Settings page exists.
- `wlr-data-control`, so clipboard managers work.

**Keybindings and actions** — configurable. Defaults:
- Super (tapped alone, on release): toggle launcher.
- Meta+Space / Meta+Alt+L: next / last-used keyboard layout. The compositor
  keeps the active layout per application.
- Alt+Tab / Alt+Shift+Tab: app switcher.
- Super+L: lock.
- Super+Up/Down: maximize/restore, minimize.
- Alt+F4: close.
- Super+N: notification centre.
- Super+A: control centre.
- Media, volume and brightness keys.
- Ctrl+Alt+Delete: power options.

Shell-related actions call Quickshell's IPC (`qs -c lunaria ipc call
<target> <fn>`) or an equivalent socket. No custom shell↔compositor protocol
for v1 unless Quickshell's IPC proves too slow for Alt+Tab.

**Config:** `~/.config/lunaria/compositor.toml` with keybinds, window
rules, blur and animation settings, border, cursor theme and size, keyboard layout,
touchpad options, and output scale. Reload on file change.

**Session plumbing**
- `lunaria-session` imports the environment into systemd and D-Bus, starts
  `graphical-session.target` under a `lunaria-session.target`, and runs the
  compositor.
- The compositor spawns xwayland-satellite (setting `DISPLAY`), Quickshell,
  and an xdg-desktop-portal backend (gtk) for file pickers.
- If Quickshell crashes, the compositor restarts it, rate-limited. If the
  compositor crashes, the session ends back at the login screen.
- `lunaria.desktop` is installed to `/usr/share/wayland-sessions/` (via
  `pkexec`). Binaries go to `/usr/local/bin` or `~/.local/bin`.

### Desktop interface (Quickshell config `lunaria`)

All surfaces are Quickshell windows on our compositor. Shared look comes from
`Lunaria.Ui` (colour, radius, spacing, type and motion tokens, plus common controls).

| Piece | Figma reference | Behaviour in v1 |
|---|---|---|
| Wallpaper | asset wallpapers `395:439` | Default light blue Lunaria wallpaper; configurable path. |
| Taskbar | every desktop frame; icons `253:46` | Bottom, full width, translucent with blur. Left: Lunaria launcher button, divider, pinned + running apps with three states (not opened / minimized-in-background / opened, frames in `136:205`). Right: activities pills, wifi, volume, battery %, date+time. Clicking an app: launch, focus, or minimize. Hover shows a window preview. Pinned list stored in a config file. |
| Activities pills | `270:6` "Activities" | Pills in the taskbar for screen recording (shown but inactive in v1), media playing (MPRIS, with an expandable mini player), running timer (fed by the Clock shell later; placeholder state in v1), Do Not Disturb. |
| Launcher ("Index") | `136:205` "Index" | App grid and search over installed `.desktop` entries, plus the Lunaria app shells. |
| Control centre | `270:6` | Wifi, Bluetooth, DND and other tiles; volume and brightness sliders. Real data where Quickshell exposes it, otherwise the tile is shown but disabled. |
| Notifications | `270:6` "Notification" | Quickshell is the notification server: popups, the notification centre with "clear all" and the empty state, DND. |
| Volume popup | `136:205` "Volume" | Popup on volume change or volume keys. |
| App switcher | `136:205` "App Switcher" | Alt+Tab overlay with live thumbnails. |
| Window preview | `136:205` "Window Preview" | Live thumbnail on taskbar hover. |
| Power options | `270:6` "Power Options" | Shut down, restart, log out, lock, through logind/systemd. |
| Lock screen | `136:205` "Logon" | `ext-session-lock` lock in the Logon style (big clock, date, user avatar, password via PAM through Quickshell). Also locks on idle (timeout in config) and before suspend. |
| Dialogs | `136:205` "Test dialog", "New Tag" | Shared dialog component in `Lunaria.Ui`, for the app shells and power confirmations. |

### App shells

One QML app per Figma app, each its own process (`qml` runtime or a tiny
launcher binary), with its own app-id and `.desktop` entry, so they show up in
the taskbar and launcher like normal apps. Windows are frameless with QML-drawn
window controls (Figma style), using `startSystemMove`/`startSystemResize`.

| App | Figma | Shell contents |
|---|---|---|
| Files | `248:10` | Sidebar (Recents, Favorites, Tags), toolbar, icon grid with sample files. Untagged files show no tag dot (owner note in Figma). |
| Notes | `248:10` | Note list + editor pane with sample notes. |
| Calculator | `248:10` | Display + keypad; buttons respond visually only. |
| Clock | `248:10` | World Clock / Alarms / Stopwatch / Timers tabs with sample content; the world clock may show the real time. |
| Terminal ("Console") | `248:10` | Translucent blurred window, JetBrains Mono, static prompt. Not a working terminal. |
| Settings | `136:205` (WIP) | Sidebar + Appearance page from Figma; other pages are placeholders. |
| Music | `136:205` | Player layout with sample track. |
| Weather | `136:205` (WIP) | Layout with sample forecast. |

### Assets

Export from Figma with the MCP asset tools into `assets/`: app and system icons
(SVG where available), Lunaria logos, the wallpaper set, and the taskbar icons.
Use the measured values to fill `Lunaria.Ui` tokens.

## Stages

Each stage leaves a working, demonstrable result.

1. **Compositor core:** winit + udev backends, xdg-shell, floating WM, input,
   keybinds, config, xwayland-satellite, session files. Result: a plain,
   usable session from the login screen, with a terminal app.
2. **Compositor protocols for the shell:** layer-shell, session-lock,
   foreign-toplevel, capture, decoration + SSD titlebars, output management,
   data control, idle.
3. **Shell foundation:** `Lunaria.Ui` tokens + assets, wallpaper, taskbar,
   launcher, lock screen, Quickshell auto-restart.
4. **Compositor visuals:** rounded corners, shadows, animations, blur.
5. **Remaining system UI:** control centre, notifications, volume popup,
   activities pills, app switcher, window previews, power options, custom border.
6. **App shells:** all eight.

## Calls made (not explicitly decided by the owner)

- Plasma Login stays as the display manager; the Lunaria session is added to it.
- Light theme only in v1.
- A small keyboard-layout indicator ("EN"/"UK") sits in the taskbar's status
  area, next to wifi. It isn't in the Figma, but with two layouts a hidden
  layout state is a daily annoyance. Clicking it switches layout. The compositor
  exposes the current layout to the shell (Quickshell IPC or a small socket).
- No workspaces in v1.
- Compositor draws Lunaria-styled server-side titlebars for apps that need them.
- Each app shell is its own process, not part of the Quickshell process.
- Shell actions are triggered through Quickshell IPC, not a custom protocol.
- Blur is limited to shell surfaces and windows matched by config rules, not
  every translucent window.
- The Terminal shell is visual only, even though a working terminal is easy to
  add, because the owner asked for shells only.

## Left to the builder

- Crate structure, module layout, and Smithay version (latest release).
- The exact blur algorithm and how it's tuned for the UHD 620.
- Animation curves and durations, within the Figma's feel.
- How app shells are launched (`qml` runtime vs a small launcher binary).
- Exact config file schema.
- Which `.desktop` entries are pinned to the taskbar by default (start with
  the Figma set: Files, Music, Calculator, Photos, Settings; there's no Photos
  shell, so that pin opens the system image viewer).
