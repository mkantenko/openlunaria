<img src="assets/icon.svg" width="64" height="64" alt="">

# Sprout

Created in [T3 Code](https://t3.codes).

The Sprout desktop, written in [Blood](https://blood-lang.org). Everything is in `blood/`:

| Folder | What it is |
|---|---|
| `compositor` | The Wayland compositor, `sprout-comp` |
| `bloodshell` | Taskbar, launcher, control center, notifications, lock screen |
| `apps` | Files, Notes, Calculator, Clock, Terminal, Settings, Music and Weather, each a program of its own: `sprout-files`, `sprout-notes`.. `common` is what they share |
| `kit` | The toolkit the shell and the apps are drawn with; `gallery` shows its parts |
| `dbus`, `xdg`, `scanner` | D-Bus client, desktop files, generator for the Wayland protocol code |

`make` builds it (the first time, run `blood pkg fetch` in `blood/`) and `make dev` runs it in a window of the current desktop. `make install` installs it for this user, and `make install-session` adds it to the login screen.

On installation or first start, including when you open an app on its own, Sprout copies the previous desktop’s settings and data into `~/.config/sprout` and `~/.local/share/sprout` if those folders don’t exist. It respects the XDG config and data locations at startup. The original files stay in place. `make uninstall` removes both versions’ user-installed programs and assets and keeps your settings, notes and music state.

Some features call other programs: `mpv` plays music, `ffmpeg` makes thumbnails, `curl` gets the weather, `wpctl` and `pactl` set the volume, `playerctl` answers the media keys, `gio` handles the trash, and `pdftoppm` previews PDFs.
