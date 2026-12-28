#!/bin/sh
# sh genera.sh [SEGUNDOS POR NIVEL]: rehace todos los niveles de recetas.lua en ../Faro/niveles.lua
cd "$(dirname "$0")"; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
luajit genera.lua | xargs -P "$(nproc)" -L 1 sh -c 'luajit genera.lua $1 $2 '"${1:-5}"' > '"$t"'/$1.$2' _ || { echo "Falta algún nivel: niveles.lua no se toca" >&2; exit 1; }
{ echo "-- Escrito por Faro-herramientas/genera.sh: no editar a mano (cambiar recetas.lua)."; echo "return {"
  for g in solo dobles; do echo "$g = {"; i=1; while [ -f "$t/$g.$i" ]; do cat "$t/$g.$i"; i=$((i+1)); done; echo "},"; done
  echo "}"; } > ../Faro/niveles.lua
