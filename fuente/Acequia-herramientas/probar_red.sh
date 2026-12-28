#!/bin/sh
# Dos copias con una consola.red de mentira. Uso: MODO=equipo|duelo NIVEL=1 T=40 DUELO=25 PERDIDA=.1 RETARDO=.03 CORTE=20 PAUSA=8 SALE=15 FOTO=12 SAL=/tmp/r sh probar_red.sh
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "${SAL:-/tmp/r}"
for rol in host guest; do
  tmp=$(mktemp -d); cp -r "$here/../Acequia/." "$tmp/"; cp "$here/dev_red.lua" "$tmp/dev.lua"; mkdir -p "$tmp/consola"; cp "$here/red_falsa.lua" "$tmp/consola/red.lua"
  sed -i "s/= 1280, 720/= 640, 360/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
  ( ROL=$rol GALLIUM_DRIVER=softpipe XDG_DATA_HOME="$tmp/g" SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 640x360x24" love "$tmp" 2>&1 | grep -v 'ALSA\|open device' | sed "s/^/[$rol] /"; rm -rf "$tmp" ) &
done
wait
