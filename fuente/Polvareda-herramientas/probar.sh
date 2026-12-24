#!/bin/sh
# Uso: sh probar.sh sim            carreras sin pantalla
#      GZ=fotos sh probar.sh       capturas (dev.lua), RES=2560x1440 para tableta
set -e
here=$(cd "$(dirname "$0")" && pwd); tmp=$(mktemp -d)
cp -r "$here/../Polvareda/." "$tmp/"
if [ "$1" = sim ]; then
  cp "$here/sim.lua" "$tmp/main.lua"
  echo 'function love.conf(t) for _, m in ipairs{"window","graphics","audio","joystick","touch"} do t.modules[m] = false end end' > "$tmp/conf.lua"
  exec love "$tmp"
fi
cp "$here/dev.lua" "$tmp/dev.lua"
r=${RES:-1280x720}; sed -i "s/= 1280, 720/= ${r%x*}, ${r#*x}/; s/highdpi = true/highdpi = false/" "$tmp/conf.lua"
SDL_AUDIODRIVER=dummy xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" love "$tmp"
