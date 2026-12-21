#!/usr/bin/env python3
"""Elige los ejercicios finales por tema, los revalida con Stockfish y escribe puzzles.lua."""
import json, random, hashlib, sys
import chess, chess.engine

SF = "node_modules/stockfish/bin/stockfish-19-lite-single.js"
OUT = "../JaqueTactico/puzzles.lua"
rng = random.Random(7)
data = json.load(open("cls.json"))
eng = chess.engine.SimpleEngine.popen_uci(["node", SF])

def ok_basic(x):
    if any(len(u) == 5 and u[4] != "q" for u in x["line"]): return False
    if len(x["line"]) > 7: return False
    if not x["expl"]: return False
    return True

def verify(x):
    b = chess.Board(x["fen"])
    infos = eng.analyse(b, chess.engine.Limit(depth=17), multipv=2)
    if infos[0]["pv"][0].uci() != x["line"][0]: return False
    s1 = infos[0]["score"].pov(b.turn);
    if len(infos) == 1: return True
    s2 = infos[1]["score"].pov(b.turn)
    if s1.is_mate() and s1.mate() > 0:
        if s1.mate() == 1: return True
        return not (s2.is_mate() and s2.mate() > 0)
    return s1.score() >= 250 and s2.score(mate_score=100000) <= min(s1.score() - 200, 130)

def mover(x):
    b = chess.Board(x["fen"])
    return b.piece_at(chess.Move.from_uci(x["line"][0]).from_square).piece_type

def last_mover(x):
    b = chess.Board(x["fen"])
    for u in x["line"][:-1]: b.push_uci(u)
    return b.piece_at(chess.Move.from_uci(x["line"][-1]).from_square).piece_type

def diff(x):
    b = chess.Board(x["fen"])
    m = chess.Move.from_uci(x["line"][0])
    forcing = b.is_capture(m) or b.gives_check(m)
    return x["nsol"] * 10 + (0 if forcing else 4) + x["npieces"] / 8.0

by = {}
for x in data:
    if ok_basic(x): by.setdefault(x["theme"], []).append(x)
for k in by: rng.shuffle(by[k])

def take(theme, n, group=None, quota=None, cond=None, used=set()):
    res, counts = [], {}
    for x in by.get(theme, []):
        if len(res) >= n: break
        if x["fen"] in used: continue
        if cond and not cond(x): continue
        if group:
            g = group(x)
            lim = quota.get(g, quota.get("*", 0)) if quota else 99
            if counts.get(g, 0) >= lim: continue
        if not verify(x): continue
        if group: counts[g] = counts.get(g, 0) + 1
        res.append(x); used.add(x["fen"])
    res.sort(key=diff)
    return res

P, N_, B, R, Q, K = 1, 2, 3, 4, 5, 6
final = []
def add(theme_id, items, sub=None, extra=False):
    for x in items:
        y = dict(x); y["t"] = theme_id; y["sub"] = sub; y["x"] = extra
        final.append(y)

natural = lambda x: x.get("tag") == "partida"
add("colgada", take("colgada", 5, cond=natural) + take("colgada", 4, cond=lambda x: not natural(x)))
add("horquilla", take("horquilla", 10, group=mover, quota={N_: 4, P: 2, Q: 2, "*": 1}))
add("clavada", take("clavada", 8))
add("enfilada", take("enfilada", 8, group=mover, quota={R: 3, B: 3, Q: 2}))
good_disc = lambda x: "captura el peón" not in x["expl"] and ("captura" in x["expl"] or "mate" in x["expl"] or "Ataque descubierto" in x["expl"])
add("descubierto", take("descubierto", 8, group=mover, quota={P: 1, N_: 3, B: 2, R: 2, Q: 0, K: 1}, cond=good_disc))
add("doble", take("doble", 8, group=lambda x: x["nsol"], quota={1: 3, 2: 4, "*": 1}))
two = lambda x: x["nsol"] >= 2
add("defensor", take("defensor", 8, cond=two))
add("desviacion", take("desviacion", 8, cond=two))
add("mate1", take("mate1", 10, group=last_mover, quota={Q: 3, R: 2, B: 2, N_: 2, P: 1, K: 0}))
add("pasillo", take("pasillo", 4, cond=lambda x: x["nsol"] == 1) + take("pasillo", 5, cond=lambda x: x["nsol"] == 2))
add("mate2", take("mate2", 9, group=mover, quota={Q: 4, R: 2, B: 1, N_: 2, P: 1, K: 0}))
add("mate2", take("mate3", 3), sub="mate3")
# extras para el entrenamiento mixto
for th, n in (("horquilla", 10), ("clavada", 5), ("enfilada", 6), ("descubierto", 0), ("doble", 4), ("mate1", 6), ("pasillo", 4), ("mate2", 10), ("mate3", 4), ("colgada", 4), ("defensor", 3), ("desviacion", 2)):
    add("mate2" if th == "mate3" else th, take(th, n), sub=("mate3" if th == "mate3" else None), extra=True)
add("descubierto", take("descubierto", 8, cond=good_disc), extra=True)
eng.quit()

def lua_str(s): return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'
PRE = {"colgada": "co", "horquilla": "ho", "clavada": "cl", "enfilada": "en", "descubierto": "de", "doble": "do", "defensor": "df",
       "desviacion": "dv", "mate1": "m1", "pasillo": "pa", "mate2": "m2"}
lines = ["-- Generado por herramientas/select.py. Posiciones compuestas y verificadas con Stockfish.", "return {"]
from collections import Counter
cnt = Counter()
for x in final:
    b = chess.Board(x["fen"])
    # recorta jugadas finales que no aportan (ni captura ni mate)
    def last_is_payoff(line):
        bb = b.copy()
        for u in line[:-1]: bb.push_uci(u)
        m = chess.Move.from_uci(line[-1])
        cap = bb.is_capture(m); bb.push(m)
        return cap or bb.is_checkmate()
    line = list(x["line"])
    while len(line) >= 3 and not last_is_payoff(line): line = line[:-2]
    x["line"] = line; x["nsol"] = (len(line) + 1) // 2
    nl = len(x["line"])
    cont = []
    is_mate = x["theme"] in ("mate1", "mate2", "mate3", "pasillo") or False
    bb = b.copy()
    for u in x["line"]: bb.push_uci(u)
    is_mate = bb.is_checkmate()
    if not is_mate and x["nsol"] == 1:
        for u in x["pv"][nl:nl + 2]:
            m = chess.Move.from_uci(u)
            if m not in bb.legal_moves: break
            cont.append(u); bb.push(m)
        if len(cont) == 2:
            b3 = b.copy()
            for u in x["line"] + cont[:1]: b3.push_uci(u)
            if not b3.is_capture(chess.Move.from_uci(cont[1])): cont = []
        else: cont = []
        if x["t"] == "colgada": cont = []
    pid = PRE[x["t"]] + hashlib.md5(x["fen"].encode()).hexdigest()[:6]
    f = [f'id = "{pid}"', f't = "{x["t"]}"', f'fen = "{x["fen"]}"',
         "line = { " + ", ".join(f'"{u}"' for u in x["line"]) + " }",
         "cont = { " + ", ".join(f'"{u}"' for u in cont) + " }",
         "expl = " + lua_str(x["expl"]),
         "marks = { " + ", ".join(f'"{s}"' for s in x["marks"]) + " }",
         f'n = {x["nsol"]}']
    if is_mate: f.append("mate = true")
    if x["sub"]: f.append(f'sub = "{x["sub"]}"')
    if x["x"]: f.append("x = true")
    lines.append("  { " + ", ".join(f) + " },")
    cnt[(x["t"], x["x"])] += 1
lines.append("}")
open(OUT, "w").write("\n".join(lines) + "\n")
print(sorted(cnt.items()))
print(len(final))
