#!/bin/bash
# Installs this branch over the user's dash-to-dock, for shell versions that
# the upstream master (v106, GNOME 45+) cannot serve.
#
# The stylesheet is NOT compiled from _stylesheet.scss unless sassc or sass is
# available: our additions are plain CSS delimited by the marker below, so they
# are simply re-appended to whatever stylesheet is currently installed. That
# works both over our own install and over a stock one that overwrote it.
set -euo pipefail

UUID=dash-to-dock@micxgx.gmail.com
SRC=$(cd "$(dirname "$0")" && pwd)
DEST=${1:-$HOME/.local/share/gnome-shell/extensions/$UUID}
MARKER='/* macOS-like look and feel'

[ -d "$DEST" ] || { echo "No extension at $DEST" >&2; exit 1; }

for f in *.js Settings.ui metadata.json; do
    cp -- "$SRC/$f" "$DEST/$f"
done
cp -- "$SRC/schemas/"*.gschema.xml "$DEST/schemas/"
glib-compile-schemas "$DEST/schemas/"

if command -v sassc >/dev/null; then
    sassc --omit-map-comment "$SRC/_stylesheet.scss" "$DEST/stylesheet.css"
elif command -v sass >/dev/null; then
    sass --no-source-map "$SRC/_stylesheet.scss" "$DEST/stylesheet.css"
else
    # Drop a previously appended block, then append the current one. Matched as
    # a fixed string: the marker starts with '/*', which is not a literal in a
    # regex.
    tmp=$(mktemp)
    awk -v marker="$MARKER" 'index($0, marker) == 1 { exit } { print }' \
        "$DEST/stylesheet.css" > "$tmp"
    printf '\n' >> "$tmp"
    awk -v marker="$MARKER" 'index($0, marker) == 1 { found = 1 } found' \
        "$SRC/_stylesheet.scss" >> "$tmp"
    mv -- "$tmp" "$DEST/stylesheet.css"
fi

echo "Installed $(git -C "$SRC" rev-parse --short HEAD) ($(git -C "$SRC" branch --show-current)) into $DEST"
echo "Reload the shell to pick it up: Alt+F2, then r, then Enter (X11)."
