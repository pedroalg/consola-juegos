#!/bin/sh
# Dos copias de Bigotes conectadas con una consola.red de mentira. Uso: T=60 PERDIDA=.1 CORTE=50 sh probar_red.sh
here=$(cd "$(dirname "$0")" && pwd)
export LOVE_GRAPHICS_USE_OPENGLES=1 SDL_AUDIODRIVER=dummy ALSOFT_DRIVERS=null DEV=1
for rol in host guest; do
  tmp=$(mktemp -d); cp -r "$here/../Bigotes/." "$tmp/"; cp "$here/dev_red.lua" "$tmp/dev.lua"
  mkdir -p "$tmp/consola"; cp "$here/../Golazo-herramientas/red_falsa.lua" "$tmp/consola/red.lua"
  (cd "$tmp" && ROL=$rol XDG_DATA_HOME="$tmp/datos" xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" love . 2>&1 | grep -v ALSA | sed "s/^/[$rol] /"; mkdir -p /tmp/red_fotos; find "$tmp/datos" -name '*.png' -exec cp {} /tmp/red_fotos/ \; ; rm -rf "$tmp") &
done
wait
