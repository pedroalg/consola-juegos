#!/usr/bin/env python3
"""Genera candidatos a ejercicio tactico con partidas ruidosas de Stockfish.
Uso: gen.py SEED SALIDA.jsonl SEGUNDOS
"""
import sys, json, random, time
import chess, chess.engine

SF = "node_modules/stockfish/bin/stockfish-19-lite-single.js"
seed = int(sys.argv[1]); out = sys.argv[2]; budget = float(sys.argv[3])
rng = random.Random(seed)
eng = chess.engine.SimpleEngine.popen_uci(["node", SF])
t0 = time.time()

def cp(score, turn):
    return score.pov(turn).score(mate_score=100000)

def analyse(board, depth, mpv):
    infos = eng.analyse(board, chess.engine.Limit(depth=depth), multipv=mpv)
    res = []
    for i in infos:
        if "pv" not in i or not i["pv"]:
            continue
        sc = i["score"].pov(board.turn)
        res.append((i["pv"][0], sc.score(mate_score=100000), sc.mate(), [m.uci() for m in i["pv"]]))
    return res

def unique(res, first):
    if not res:
        return False
    if len(res) == 1:
        return True
    (m1, s1, mate1, _), (m2, s2, mate2, _) = res[0], res[1]
    if mate1 is not None and mate1 > 0:
        if mate1 == 1:
            return True
        return not (mate2 is not None and mate2 > 0)
    if first:
        return s1 >= 200 and s2 <= min(s1 - 200, 120)
    return s1 >= 200 and s2 <= s1 - 150

def solve(board):
    b = board.copy()
    line = []
    res = analyse(b, 15, 2)
    if not unique(res, True):
        return None
    root = res[0]
    for k in range(4):
        best = res[0][0]
        b.push(best); line.append(best.uci())
        if b.is_game_over():
            break
        rep = analyse(b, 13, 1)
        if not rep:
            break
        b.push(rep[0][0])
        if b.is_game_over():
            b.pop(); break
        res = analyse(b, 14, 2)
        if k == 3 or not unique(res, False):
            b.pop(); break
        line.append(rep[0][0].uci())
    return dict(line=line, score=root[1], mate=root[2], pv=root[3])

n_games = 0; n_found = 0
f = open(out, "a")
while time.time() - t0 < budget:
    board = chess.Board()
    n_games += 1
    prev = 0  # evaluacion desde el punto de vista del que acaba de mover, antes de su jugada
    lopsided = 0
    hist_eval = []
    while not board.is_game_over() and board.ply() < 140:
        ply = board.ply()
        res = analyse(board, 9 if ply >= 8 else 6, 4)
        if not res:
            break
        s1 = res[0][1]
        # cribado
        if ply >= 10 and len(res) >= 2:
            s2 = res[1][1]
            cand = False
            if res[0][2] is not None and res[0][2] > 0 and res[0][2] <= 3:
                cand = True
            elif s1 >= 200 and s2 <= min(s1 - 200, 150):
                cand = True
            # el rival acababa de estar "bien": no queremos posiciones ya ganadas
            before = -hist_eval[-1] if hist_eval else 0   # eval del bando actual antes de la ultima jugada rival
            if cand and before < 300:
                last = board.peek()
                trivial = board.is_capture(res[0][0]) and res[0][0].to_square == last.to_square and board.piece_at(last.to_square) is not None and len(board.move_stack) and False
                sol = solve(board)
                if sol:
                    rec = dict(fen=board.fen(), last=last.uci(), before=before, **sol)
                    # era captura la ultima jugada rival? (para descartar recapturas triviales)
                    bb = board.copy(); bb.pop()
                    rec["last_capture"] = bb.is_capture(last)
                    f.write(json.dumps(rec) + "\n"); f.flush()
                    n_found += 1
        hist_eval.append(s1)
        if abs(s1) > 800:
            lopsided += 1
            if lopsided > 6:
                break
        # elegir jugada: casi siempre un jugador "miope" (profundidad 1-3) que cae en tácticas de dos jugadas
        if ply < 8:
            mv = rng.choice(res)[0]
        else:
            r = rng.random()
            if r < 0.07 and len(res) > 1:
                mv = rng.choice(res[1:])[0]
            elif r < 0.17:
                mv = res[0][0]
            else:
                sh = analyse(board, rng.choice([1, 2, 2, 3, 3]), 1)
                mv = sh[0][0] if sh else res[0][0]
        board.push(mv)
    if n_games % 10 == 0:
        print(f"seed {seed}: {n_games} partidas, {n_found} candidatos, {time.time()-t0:.0f}s", flush=True)
eng.quit()
print("fin", n_games, n_found)
