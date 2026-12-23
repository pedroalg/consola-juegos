#!/bin/sh
# Uso: GZ=sim|shots|human sh probar.sh   (necesita love y xvfb-run)
set -e
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
cp -r "$here/../Golazo/." "$tmp/"
cp "$here/dev.lua" "$tmp/dev.lua"
# RES=2560x1440 prueba a resolución de tableta
SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" love "$tmp"
