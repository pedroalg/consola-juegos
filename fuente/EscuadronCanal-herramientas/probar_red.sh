#!/bin/sh
# Dobles: dos copias con una consola.red de mentira. Uso: SAL=/tmp/r PERDIDA=.1 RETARDO=.03 sh probar_red.sh
# Otras: CORTE=20 corta a los 20 s, MISION=1..6, TRAMO=1..4, T=40 segundos, FOTOS=5,12 (segundos en que las dos capturan), SALE=15 (la invitada lo deja), GANA=9 (la anfitriona gana), PAUSA=6 (la invitada pierde el foco y la anfitriona sigue), PUERTO.
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "${SAL:-/tmp}"
for rol in host guest; do
  tmp=$(mktemp -d)
  cp -r "$here/../EscuadronCanal/." "$tmp/"
  cp "$here/dev_red.lua" "$tmp/dev.lua"; cp "$here/piloto.lua" "$tmp/"
  mkdir -p "$tmp/consola"; cp "$here/red_falsa.lua" "$tmp/consola/red.lua"
  r=${RES:-640x360}; [ $rol = guest ] && r=${RES2:-$r}
  sed -i "s/= 1280, 720/= ${r%x*}, ${r#*x}/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
  GALLIUM_DRIVER=softpipe ROL=$rol XDG_DATA_HOME="$tmp/g" SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp" 2>&1 | grep -v ALSA | sed "s/^/[$rol] /" &
done
wait
