#!/bin/sh
# Dobles: dos copias con una consola.red de mentira. Uso: SAL=/tmp/r PERDIDA=.1 RETARDO=.03 sh probar_red.sh
# Otras: CORTE=20 corta a los 20 s, MODO=1..3, CIR=1..4, T=100, RES, RES2 (tamaño de la invitada), PUERTO (para lanzar varias a la vez).
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "${SAL:-/tmp}"
for rol in host guest; do
  tmp=$(mktemp -d)
  cp -r "$here/../Polvareda/." "$tmp/"
  cp "$here/dev.lua" "$here/dev_red.lua" "$tmp/"
  mkdir -p "$tmp/consola"; cp "$here/red_falsa.lua" "$tmp/consola/red.lua"
  r=${RES:-640x360}; [ $rol = guest ] && r=${RES2:-$r}
  sed -i "s/= 1280, 720/= ${r%x*}, ${r#*x}/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
  GZ=red ROL=$rol XDG_DATA_HOME="$tmp/g" SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp" 2>&1 | grep -v ALSA | sed "s/^/[$rol] /" &
done
wait
