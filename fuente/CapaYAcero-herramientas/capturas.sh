#!/bin/sh
# Capturas con LÖVE real: capturas.sh CAPÍTULO PUNTOS.txt SALIDA/   (apt-get install love xvfb)
# Cada línea de PUNTOS: nombre x pies [t:segundos] [f:bandera] [strip:x de pantalla -> diez fotogramas seguidos de esa zona]
AQUI=$(cd "$(dirname "$0")" && pwd); D=$(mktemp -d); mkdir -p "$3"
cp -r "$AQUI/../CapaYAcero" "$D/j"; mv "$D/j/main.lua" "$D/j/juego.lua"; cp "$AQUI/capturas_main.lua" "$D/j/main.lua"
XDG_DATA_HOME="$D" PTS="$2" SD="$3" ACT="$1" GALLIUM_DRIVER=softpipe ALSOFT_DRIVERS=null xvfb-run -a -s "-screen 0 1280x720x24" love "$D/j"
