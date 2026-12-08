import QtQuick
Window { visible: true; width: 573; height: 366; Loader { source: "_prev.qml"; onStatusChanged: console.log("status", status, sourceComponent ? "" : "") } }
