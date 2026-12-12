pragma Singleton
import QtQuick
import Quickshell

// The shell popup that is open, by name. Only one can be open: opening one closes the rest.
// Names: "launcher", "controlcenter", "notifications", "miniplayer", "power".
Singleton {
    id: root
    property string current: ""

    function open(name) { current = name; }
    function close(name) { if (current === name) current = ""; }
    function toggle(name) { current = current === name ? "" : name; }
    function closeAll() { current = ""; }
}
