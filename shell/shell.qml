// Lunaria isn't a desktop Qt recognises (XDG_CURRENT_DESKTOP=Lunaria), so Qt
// falls back to the bare hicolor theme and most app icons don't resolve. Pin a
// full theme; breeze-dark suits the shell's dark glass surfaces.
//@ pragma IconTheme breeze-dark
import Quickshell
import "wallpaper"
import "taskbar"
import "launcher"
import "controlcenter"
import "osd"
import "notifications"
import "switcher"
import "power"
import "lock"

ShellRoot {
    Wallpaper {}
    Taskbar {}
    Launcher {}
    ControlCenter {}
    VolumeOsd {}
    Notifications {}
    Switcher {}
    PowerDialog {}
    Lock {}
}
