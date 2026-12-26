<img src="assets/icon.svg" width="64" height="64" alt="">

# openlunaria

Created in [T3 Code](https://t3.codes).

![The Lunaria desktop with its taskbar](docs/screenshot.png)

This is an unofficial experiment. It is not affiliated with LunariaOS.

The Lunaria desktop, written in [Blood](https://blood-lang.org). Everything is in `blood/`:

| Folder | What it is |
|---|---|
| `compositor` | The Wayland compositor, `lunaria-comp` |
| `bloodshell` | Taskbar, launcher, control center, notifications, lock screen |
| `apps` | Files, Notes, Calculator, Clock, Terminal, Settings, Music and Weather, each a program of its own: `lunaria-files`, `lunaria-notes`.. `common` is what they share |
| `kit` | The toolkit the shell and the apps are drawn with; `gallery` shows its parts |
| `dev` | Builds everything and runs it in a window of the current desktop |
| `dbus`, `xdg`, `scanner` | D-Bus client, desktop files, generator for the Wayland protocol code |

`make` builds it (the first time, run `blood pkg fetch` in `blood/`) and `blood run dev` in `blood/`, or `make dev`, runs it in a window of the current desktop. `make install` installs it for this user, and `make install-session` adds it to the login screen.

Some features call other programs: `mpv` plays music, `ffmpeg` makes thumbnails, `curl` gets the weather, `wpctl` and `pactl` set the volume, `playerctl` answers the media keys, `gio` handles the trash, and `pdftoppm` previews PDFs.

## Credits

Design by Maksieku. Most of the small interface icons come from public sets, listed with their licences in [CREDITS.md](assets/icons/ui/CREDITS.md).

## Licence

The code is under the [GNU GPL, version 3 or later](LICENSE). That does not cover the artwork in `assets`. The fonts there are under the SIL Open Font License; their licences are beside them.
