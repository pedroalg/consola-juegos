#!/bin/sh
# GZ=fotos SAL=/tmp/f RES=844x390 sh probar.sh   capturas de todas las pantallas (2048x1536 iPad)
# GZ=mandos sh probar.sh                         toques, teclas, pausa, final y guardado
# GZ=tableros RES=393x852 SAL=/tmp/t sh probar.sh   todos los niveles y el tamaño de casilla
set -e
here=$(cd "$(dirname "$0")" && pwd); tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp -r "$here/../Acequia/." "$tmp/"; cp "$here/dev.lua" "$tmp/dev.lua"; SAL=${SAL:-/tmp/f}; mkdir -p "$SAL"; SAL=$(cd "$SAL" && pwd); export SAL
r=${RES:-1280x720}; sed -i "s/= 1280, 720/= ${r%x*}, ${r#*x}/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
GALLIUM_DRIVER=softpipe XDG_DATA_HOME="$tmp/datos" SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp" 2>&1 | grep -v ALSA
