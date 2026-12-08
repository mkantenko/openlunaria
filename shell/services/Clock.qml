pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property date date: sc.date
    readonly property string time: Qt.formatDateTime(sc.date, "HH:mm")
    readonly property string timeSeconds: Qt.formatDateTime(sc.date, "HH:mm:ss")
    readonly property string dateShort: Qt.formatDateTime(sc.date, "dd.MM.yyyy")
    readonly property string dateLong: Qt.formatDateTime(sc.date, "dddd, d MMMM")
    function format(f) { return Qt.formatDateTime(sc.date, f); }
    SystemClock { id: sc; precision: SystemClock.Seconds }
}
