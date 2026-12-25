<img src="assets/icon.svg" width="64" height="64" alt="">

# openlunaria

Created in [T3 Code](https://t3.codes).

The Lunaria desktop, written in [Blood](https://blood-lang.org). Everything is in `blood/`:

| Folder | What it is |
|---|---|
| `compositor` | The Wayland compositor, `lunaria-comp` |
| `bloodshell` | Taskbar, launcher, control center, notifications, lock screen |
| `apps` | Files, Notes, Calculator, Clock, Terminal, Settings, Music and Weather, each a program of its own: `lunaria-files`, `lunaria-notes`.. `common` is what they share |
| `kit` | The toolkit the shell and the apps are drawn with; `gallery` shows its parts |
| `dbus`, `xdg`, `scanner` | D-Bus client, desktop files, generator for the Wayland protocol code |

`make` builds it (the first time, run `blood pkg fetch` in `blood/`) and `make dev` runs it in a window of the current desktop. `make install` installs it for this user, and `make install-session` adds it to the login screen.

Some features call other programs: `mpv` plays music, `ffmpeg` makes thumbnails, `curl` gets the weather, `wpctl` and `pactl` set the volume, `playerctl` answers the media keys, `gio` handles the trash, and `pdftoppm` previews PDFs.
