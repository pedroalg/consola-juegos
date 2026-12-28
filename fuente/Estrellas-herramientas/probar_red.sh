#!/bin/sh
# Dobles: dos copias con una consola.red de mentira. Uso: SAL=/tmp/r PERDIDA=.1 RETARDO=.03 sh probar_red.sh
# Otras: CORTE=20 corta a los 20 s, NOCHE=1..15, LIBRE=1 duelo, T=40 segundos, FOTOS=5,12, SALE=15 (la invitada lo deja), PAUSA=8 (la invitada pierde el foco y la anfitriona sigue), PUERTO.
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "${SAL:-/tmp/r}"
for rol in host guest; do
  tmp=$(mktemp -d); cp -r "$here/../Estrellas/." "$tmp/"; cp "$here/dev_red.lua" "$tmp/dev.lua"
  mkdir -p "$tmp/consola"; cp "$here/red_falsa.lua" "$tmp/consola/red.lua"
  r=${RES:-640x360}; sed -i "s/= 1280, 720/= ${r%x*}, ${r#*x}/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
  ( ROL=$rol XDG_DATA_HOME="$tmp/g" SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp" 2>&1 | grep -v 'ALSA\|open device' | sed "s/^/[$rol] /"; rm -rf "$tmp" ) &
done
wait
