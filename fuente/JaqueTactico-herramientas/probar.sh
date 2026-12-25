#!/bin/sh
# Uso: sh probar.sh GUION [ANCHOxALTO] [CARPETA_CAPTURAS]   (GUION: tour, all, solve, blunder)
cd "$(dirname "$0")"
tmp=$(mktemp -d); cp -r ../JaqueTactico/. "$tmp/"; cp dev.lua "$tmp/"
r=${2:-1280x720}; out=${3:-/tmp/jt-$1-$r}; mkdir -p "$out"
sed -i "s/t.window.width, t.window.height = 1280, 720/t.window.width, t.window.height = ${r%x*}, ${r#*x}/" "$tmp/conf.lua"
JT_SCRIPT=$1 XDG_DATA_HOME="$tmp/datos" SDL_AUDIODRIVER=dummy timeout 300 xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp" 2>&1 | grep -v "ALSA\|device"
find "$tmp/datos" -name '*.png' -exec cp {} "$out/" \;
rm -r "$tmp"; ls "$out"
