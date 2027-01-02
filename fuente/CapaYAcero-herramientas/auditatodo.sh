#!/bin/sh
# ./auditatodo.sh <carpeta> [capítulos…]: pasa el autómata con AUDITA=1 en paralelo y enseña lo que encuentra
D=$1; shift; mkdir -p "$D"; [ $# -gt 0 ] || set -- $(seq 1 17)
printf '%s\n' "$@" | xargs -P4 -I{} sh -c "AUDITA=1 timeout 300 python3 run.py . ../CapaYAcero {} > $D/{} 2>&1"
for i in "$@"; do grep 'Acto\|LuaError' "$D/$i" | cut -c1-150; grep "AUD" "$D/$i" | cut -c1-210; done
