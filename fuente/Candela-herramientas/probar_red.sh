#!/bin/sh
# Dos copias con una consola.red de mentira. Uso: SAL=/tmp/r PERDIDA=.1 RETARDO=.03 sh probar_red.sh   (PUERTO para lanzar varias a la vez, RES)
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "${SAL:-/tmp}"
for rol in host guest; do
  tmp=$(mktemp -d)
  cp -r "$here/../Candela/." "$tmp/"; cp "$here/dev_red.lua" "$tmp/dev.lua"
  mkdir -p "$tmp/consola"; cp "$here/red_falsa.lua" "$tmp/consola/red.lua"
  r=${RES:-1280x720}; sed -i "s/= 1280, 720/= ${r%x*}, ${r#*x}/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
  (ROL=$rol XDG_DATA_HOME="$tmp/g" SDL_AUDIODRIVER=dummy timeout ${T:-75} xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp" 2>&1 | grep -v "ALSA\|device" | sed "s/^/[$rol] /"; rm -r "$tmp") &
done
wait
