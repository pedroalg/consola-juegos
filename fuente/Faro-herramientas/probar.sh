#!/bin/sh
# GZ=juega sh probar.sh                              juega los 36 niveles y prueba controles y guardado (SINJIT=1, como en iOS)
# GZ=fotos SAL=/tmp/f RES=844x390 TACTIL=1 sh probar.sh   capturas (NIVELES="5 12")
# GZ=red SAL=/tmp/r sh probar.sh                     dos copias con conexión simulada (RETARDO=.05)
# GZ=cover SAL=/tmp/c sh probar.sh                  dibuja la carátula en SAL/cover.png
here=$(cd "$(dirname "$0")" && pwd); export SAL=${SAL:-/tmp/faro}; mkdir -p "$SAL"; r=${RES:-1280x720}
lanza() {
  tmp=$(mktemp -d); cp -r "$here/../Faro/." "$tmp/"; cp "$here/dev.lua" "$tmp/"
  sed -i "s/= 1280, 720/= ${r%x*}, ${r#*x}/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
  if [ "$GZ" = red ]; then mkdir "$tmp/consola"; cp "$here/red_falsa.lua" "$tmp/consola/red.lua"; fi
  printf '\nfunction A_haz(q, a) haz(q, a); hazBotones() end\nfunction A_pantalla() return pantalla end\nfunction A_titulo() aTitulo(); hazBotones() end\nrequire("dev")()\n' >> "$tmp/main.lua"
  XDG_DATA_HOME="$tmp/datos" SDL_AUDIODRIVER=dummy timeout 100 xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp" 2>&1 | grep -v "ALSA\|open device" | sed "s/^/$1/"
  rm -rf "$tmp"
}
if [ "$GZ" = red ]; then ROL=host lanza "[anfitriona] " & ROL=guest lanza "[invitada] " & wait; else lanza ""; fi
