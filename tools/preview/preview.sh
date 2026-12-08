#!/usr/bin/env bash
# Render a QML content Item offscreen to a PNG.
# usage: preview.sh <qml-file> <out.png> [width height]
set -euo pipefail
[ $# -ge 2 ] || { echo "usage: $0 <qml-file> <out.png> [w h]" >&2; exit 2; }
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
src="$(realpath "$1")"; out="$(realpath -m "$2")"
w="${3:-800}"; h="${4:-600}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
sed -e "s|@W@|$w|" -e "s|@H@|$h|" -e "s|@SRC@|file://$src|g" -e "s|@OUT@|$out|" \
    "$here/Preview.qml" > "$tmp/Preview.qml"
export QT_QPA_PLATFORM=offscreen
export QML_IMPORT_PATH="$root/ui${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"
qml -I "$root/ui" "$tmp/Preview.qml"
[ -s "$out" ] || { echo "preview: no output written" >&2; exit 1; }
