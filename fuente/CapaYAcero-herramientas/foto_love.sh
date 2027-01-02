#!/bin/sh
# ./foto_love.sh <acto> <salida> "x,y[,s[,marea]]" ...   (necesita love y xvfb-run)
AQUI=$(cd "$(dirname "$0")" && pwd); ACTO=$1; SALIDA=$2; shift 2; mkdir -p "$SALIDA"
T=$(mktemp -d); cp -r "$AQUI/../CapaYAcero/." "$T/"; mv "$T/main.lua" "$T/juego.lua"; cp "$AQUI/foto_love.lua" "$T/main.lua"
ACTO=$ACTO SALIDA=$(cd "$SALIDA" && pwd) FOTOS="$*" GALLIUM_DRIVER=softpipe SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 1280x720x24" love "$T"; rm -rf "$T"
