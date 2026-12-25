#!/bin/sh
# Uso: sh probar.sh [ANCHOxALTO] [CARPETA_CAPTURAS] [tactil]. Con VID_DOBLES=1, las pantallas a dobles. Necesita love 11.5 y xvfb-run.
aqui=$(cd "$(dirname "$0")" && pwd); juego=${JUEGO:-$aqui/../Vidriera}
r=${1:-1280x720}; out=${2:-/tmp/vidriera-$r}; mkdir -p "$out"; tmp=$(mktemp -d)
cp -r "$juego/." "$tmp/"; cp "$aqui/dev.lua" "$tmp/"
sed -i "s/width = 1280/width = ${r%x*}/; s/height = 720/height = ${r#*x}/" "$tmp/conf.lua"
[ -n "$3" ] && export VID_TACTIL=1 && sed -i '1s/^/love.system.getOS = function() return "iOS" end /' "$tmp/main.lua"
[ -n "$VID_DOBLES" ] && sed -i '1s/^/RED_BUZON = {} package.preload["consola.red"] = function() return { listo = function() return true end, sesion = function() return 1 end, anfitrion = function() return true end, enviar = function() return true end, enviarRapido = function() return true end, mensajes = function() return function() return table.remove(RED_BUZON, 1) end end } end /' "$tmp/main.lua"
printf '\nVID = { juego = function() return game end }\nrequire("dev")\n' >> "$tmp/main.lua"
XDG_DATA_HOME="$tmp/datos" SDL_AUDIODRIVER=dummy timeout 90 xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp" 2>&1 | grep -v "ALSA\|device"
find "$tmp/datos" -name '*.png' -exec cp {} "$out/" \;
rm -r "$tmp"; ls "$out"
