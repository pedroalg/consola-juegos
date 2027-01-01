#!/bin/sh
# sh probar.sh sim [N=12 TORPE=.35]      partidas sin pantalla con piloto automático
# GZ=fotos SAL=/tmp/f sh probar.sh       capturas (dev.lua). RES=2048x1536 para iPad, TACTIL=1 con botones
set -e
here=$(cd "$(dirname "$0")" && pwd); tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp -r "$here/../EscuadronCanal/." "$tmp/"
if [ "$1" = sim ] || [ "$1" = jefe ]; then
  cp "$here/$1.lua" "$tmp/main.lua"; cp "$here/piloto.lua" "$tmp/"
  echo 'function love.conf(t) for _, m in ipairs{"window","graphics","audio","sound","joystick","touch","mouse","keyboard"} do t.modules[m] = false end end' > "$tmp/conf.lua"
  love "$tmp"; exit
fi
cp "$here/dev.lua" "$here/piloto.lua" "$tmp/"
r=${RES:-1280x720}; sed -i "s/= 1280, 720/= ${r%x*}, ${r#*x}/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
[ "$GZ" = mandos ] && export XDG_DATA_HOME="$tmp/datos"
GALLIUM_DRIVER=softpipe SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp"
