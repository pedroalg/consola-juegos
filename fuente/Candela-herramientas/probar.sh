#!/bin/sh
# GZ=fotos|menus|prueba|ritmo sh probar.sh   (RES=2048x1536, SAL=carpeta, CAM=2, TACTIL=1)
set -e
here=$(cd "$(dirname "$0")" && pwd); tmp=$(mktemp -d)
cp -r "$here/../Candela/." "$tmp/"; cp "$here/dev.lua" "$tmp/dev.lua"
r=${RES:-1280x720}; sed -i "s/= 1280, 720/= ${r%x*}, ${r#*x}/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
# si hay un error, LÖVE se queda en su pantalla azul: se corta a los MAX segundos
SDL_AUDIODRIVER=dummy timeout ${MAX:-420} xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp" || true; rm -r "$tmp"
