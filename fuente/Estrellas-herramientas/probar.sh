#!/bin/sh
# sh probar.sh sim [N=12]                     partidas sin pantalla, máquina contra máquina
# GZ=fotos SAL=/tmp/f sh probar.sh            capturas de todas las pantallas (dev.lua). RES=2048x1536 iPad, 844x390 iPhone; TACTIL=1 con botones
# GZ=mandos sh probar.sh                      dedo, teclas, dos en un aparato, pausa, final y guardado
set -e
here=$(cd "$(dirname "$0")" && pwd); tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp -r "$here/../Estrellas/." "$tmp/"
if [ "$1" = sim ]; then
  cp "$here/sim.lua" "$tmp/main.lua"
  echo 'function love.conf(t) for _, m in ipairs{"window","graphics","audio","sound","joystick","touch","mouse","keyboard"} do t.modules[m] = false end end' > "$tmp/conf.lua"
  love "$tmp"; exit
fi
cp "$here/dev.lua" "$tmp/dev.lua"; mkdir -p "${SAL:-/tmp/f}"
r=${RES:-1280x720}; sed -i "s/= 1280, 720/= ${r%x*}, ${r#*x}/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
XDG_DATA_HOME="$tmp/datos" SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 ${r}x24" love "$tmp" 2>&1 | grep -v ALSA
