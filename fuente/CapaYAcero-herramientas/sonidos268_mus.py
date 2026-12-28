"""Músicas, ambientes y efectos de los capítulos 9 a 12 (2.68). Usa las funciones de sonidos.py sin rehacer lo demás."""
import os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'sonidos.py'), encoding='utf8').read()
i = src.index('\nE = []'); exec(compile(src[:i], 'sonidos.py', 'exec'))
for n, bpm in dict(brigida=60, asedio=120, ingenio=108, navidad=96, marques=126).items():
    seg = 60/bpm*4; musica(n, 0.3, int((51.0)//seg)*4, bpm, dict(brigida=.06, asedio=.075, ingenio=.065, navidad=.055, marques=.075)[n])
for n in ('ventisca', 'ingenio', 'navidad'): ambiente('amb_'+n, 'v268-amb_'+n, dict(ventisca=.1, ingenio=.09, navidad=.09)[n])
efecto('hacha1', 'v268-hacha1', 1.0, vol=.3); efecto('hacha2', 'v268-hacha2', 1.0, vol=.3)
efecto('ariete1', 'v268-ariete', 1.8, vol=.4); efecto('soplo1', 'v268-soplo', .9, vol=.2); efecto('metal1', 'v268-metal', 1.8, vol=.18)
efecto('alud1', 'v268-alud', 9.5, desde=0, vol=.3)
musica('epilogo', .3, 48, 60, .055)      # epílogo (2.69)
