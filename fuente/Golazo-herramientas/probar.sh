#!/bin/sh
# Uso: GZ=sim|shots|human sh probar.sh   (necesita love y xvfb-run)
set -e
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
cp -r "$here/../Golazo/." "$tmp/"
cp "$here/dev.lua" "$tmp/dev.lua"
MOB=$MOB SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 1280x720x24" love "$tmp"
