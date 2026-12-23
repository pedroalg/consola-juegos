#!/bin/sh
# Dos copias de Golazo conectadas con una consola.red de mentira. Uso: T=60 sh probar_red.sh
here=$(cd "$(dirname "$0")" && pwd)
for rol in host guest; do
  tmp=$(mktemp -d)
  cp -r "$here/../Golazo/." "$tmp/"
  cp "$here/dev.lua" "$tmp/dev.lua"
  mkdir -p "$tmp/consola"; cp "$here/red_falsa.lua" "$tmp/consola/red.lua"
  GZ=red ROL=$rol SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" love "$tmp" 2>&1 | grep -v ALSA | sed "s/^/[$rol] /" &
done
wait
