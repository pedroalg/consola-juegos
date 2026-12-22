#!/usr/bin/env python3
"""Compone posiciones didácticas: posición tranquila al azar + motivo táctico detectado + verificación con Stockfish.
Uso: compose.py SEED SALIDA.jsonl SEGUNDOS
"""
import sys, json, random, time
import chess, chess.engine

SF = "node_modules/stockfish/bin/stockfish-19-lite-single.js"
seed = int(sys.argv[1]); out = sys.argv[2]; budget = float(sys.argv[3])
rng = random.Random(seed)
eng = chess.engine.SimpleEngine.popen_uci(["node", SF])
t0 = time.time()
VAL = {chess.PAWN: 1, chess.KNIGHT: 3, chess.BISHOP: 3, chess.ROOK: 5, chess.QUEEN: 9, chess.KING: 100}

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
    if not res: return False
    if len(res) == 1: return True
    (m1, s1, mate1, _), (m2, s2, mate2, _) = res[0], res[1]
    if mate1 is not None and mate1 > 0:
        if mate1 == 1: return True
        return not (mate2 is not None and mate2 > 0)
    if first:
        return s1 >= 250 and s2 <= min(s1 - 200, 100)
    return s1 >= 200 and s2 <= s1 - 150

def solve(board):
    b = board.copy(); line = []
    res = analyse(b, 15, 2)
    if not unique(res, True): return None
    root = res[0]
    for k in range(4):
        best = res[0][0]
        b.push(best); line.append(best.uci())
        if b.is_game_over(): break
        rep = analyse(b, 13, 1)
        if not rep: break
        b.push(rep[0][0])
        if b.is_game_over():
            b.pop(); break
        res = analyse(b, 14, 2)
        if k == 3 or not unique(res, False):
            b.pop(); break
        line.append(rep[0][0].uci())
    return dict(line=line, score=root[1], mate=root[2], pv=root[3])

def hanging(board, color):
    opp = not color
    for sq, p in board.piece_map().items():
        if p.color != color or p.piece_type in (chess.KING, chess.PAWN): continue
        att = board.attackers(opp, sq)
        if not att: continue
        if not board.is_attacked_by(color, sq): return True
        if min(VAL[board.piece_at(a).piece_type] for a in att) < VAL[p.piece_type]: return True
    return False

def material(board, color):
    return sum(VAL[p.piece_type] for p in board.piece_map().values() if p.color == color and p.piece_type != chess.KING)

def random_position():
    b = chess.Board(None)
    npieces = rng.choice([1, 2, 2, 3, 3, 3, 4, 4, 5])
    pool = [chess.ROOK, chess.ROOK, chess.BISHOP, chess.KNIGHT, chess.BISHOP, chess.KNIGHT]
    types = rng.sample(pool, min(npieces, len(pool)))
    if rng.random() < 0.6 and npieces >= 2:
        types[0] = chess.QUEEN
    wt = list(types); bt = list(types)
    if rng.random() < 0.4:
        i = rng.randrange(len(bt))
        if bt[i] == chess.BISHOP: bt[i] = chess.KNIGHT
        elif bt[i] == chess.KNIGHT: bt[i] = chess.BISHOP
    endgame = npieces <= 2
    def put_king(color):
        if endgame and rng.random() < 0.5:
            f = rng.randrange(8); r = rng.choice([0, 1, 1, 2])
        else:
            f = rng.choice([6, 6, 6, 7, 2, 1, 6, 4]); r = rng.choice([0, 0, 0, 0, 1])
        sq = chess.square(f, r if color else 7 - r)
        b.set_piece_at(sq, chess.Piece(chess.KING, color))
        return f
    wkf = put_king(True); bkf = put_king(False)
    if chess.square_distance(b.king(True), b.king(False)) < 2: return None
    # peones
    occ = {}
    for color, kf in ((True, wkf), (False, bkf)):
        n = rng.choice([3, 4, 5, 5, 6, 6, 7])
        files = rng.sample(range(8), n)
        for f in files:
            if abs(f - kf) <= 1 and rng.random() < 0.8:
                r = rng.choice([1, 1, 1, 2])
            else:
                r = rng.choice([1, 1, 2, 2, 3, 3, 4])
            rr = r if color else 7 - r
            sq = chess.square(f, rr)
            if b.piece_at(sq): continue
            # no cruzados en la misma columna
            if color is False and f in occ and occ[f] >= rr: continue
            b.set_piece_at(sq, chess.Piece(chess.PAWN, color))
            if color: occ[f] = rr
    def put(pt, color):
        for _ in range(30):
            f = rng.randrange(8)
            if pt == chess.ROOK:
                r = rng.choice([0, 0, 0, 1, 2, 3, 4, 5, 6, 7]) if rng.random() < 0.85 else rng.randrange(8)
            elif pt == chess.QUEEN:
                r = rng.choice([0, 1, 1, 2, 2, 3, 3, 4, 5])
            else:
                r = rng.choice([0, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 5])
            sq = chess.square(f, r if color else 7 - r)
            if not b.piece_at(sq):
                b.set_piece_at(sq, chess.Piece(pt, color)); return True
        return False
    for pt in wt:
        if not put(pt, True): return None
    for pt in bt:
        if not put(pt, False): return None
    b.turn = chess.WHITE
    if not b.is_valid() or b.is_check(): return None
    if abs(material(b, True) - material(b, False)) > 1: return None
    if hanging(b, True) or hanging(b, False): return None
    return b

def ray_behind(board, src, mid):
    df = chess.square_file(mid) - chess.square_file(src); dr = chess.square_rank(mid) - chess.square_rank(src)
    sf = (df > 0) - (df < 0); sr = (dr > 0) - (dr < 0)
    f, r = chess.square_file(mid) + sf, chess.square_rank(mid) + sr
    while 0 <= f < 8 and 0 <= r < 8:
        sq = chess.square(f, r)
        if board.piece_at(sq): return sq
        f += sf; r += sr
    return None

def motifs(b):
    """devuelve lista de (jugada, etiqueta) con motivo táctico aparente"""
    res = []
    me, opp = b.turn, not b.turn
    sole = {}
    for x, xp in b.piece_map().items():
        if xp.color == opp and xp.piece_type not in (chess.KING, chess.PAWN) and b.is_attacked_by(me, x):
            ds = list(b.attackers(opp, x))
            if len(ds) == 1: sole[x] = ds[0]
    soled = set(sole.values())
    for m in list(b.legal_moves):
        pre_def = capd_sq = None
        if m.to_square in soled and b.piece_at(m.to_square): pre_def = True
        pre_desv = any(m.to_square in b.attacks(d) for d in soled) and b.piece_at(m.from_square).piece_type != chess.PAWN
        mover = b.piece_at(m.from_square).piece_type
        capd = b.piece_at(m.to_square)
        b.push(m)
        t = m.to_square
        tag = None
        chk = b.checkers()
        safe = (not b.is_attacked_by(opp, t)) or (b.is_attacked_by(me, t) and min(VAL[b.piece_at(a).piece_type] for a in b.attackers(opp, t)) >= VAL[mover])
        if b.is_checkmate(): tag = "mate1"
        elif len(chk) == 2: tag = "doble"
        elif len(chk) == 1 and t not in chk: tag = "descubierto"
        else:
            if safe or chk:
                targets = 0
                for q in b.attacks(t):
                    p = b.piece_at(q)
                    if p and p.color == opp and (p.piece_type == chess.KING or VAL[p.piece_type] > VAL[mover] or (VAL[p.piece_type] >= 3 and not b.is_attacked_by(opp, q))):
                        targets += 1
                if targets >= 2 and safe: tag = "horquilla"
                if not tag and mover in (chess.BISHOP, chess.ROOK, chess.QUEEN) and safe:
                    for x in b.attacks(t):
                        xp = b.piece_at(x)
                        if not xp or xp.color != opp or xp.piece_type == chess.PAWN: continue
                        y = ray_behind(b, t, x)
                        if y is None: continue
                        yp = b.piece_at(y)
                        if yp.color != opp or yp.piece_type == chess.PAWN: continue
                        if VAL[xp.piece_type] != VAL[yp.piece_type] or xp.piece_type == chess.KING:
                            tag = "linea"; break
            if not tag and chk and b.legal_moves.count() <= 2:
                tag = "forzada"
            if not tag and pre_def:
                tag = "defensor"
            if not tag and pre_desv and (chk or any(b.piece_at(q) and b.piece_at(q).color == opp and b.piece_at(q).piece_type == chess.QUEEN for q in b.attacks(t))):
                tag = "desvio"
            if not tag and not chk:
                # ataque descubierto sin jaque: una pieza propia de largo alcance gana línea sobre algo valioso
                for s in b.pieces(chess.BISHOP, me) | b.pieces(chess.ROOK, me) | b.pieces(chess.QUEEN, me):
                    if s == t: continue
                    for x in b.attacks(s):
                        xp = b.piece_at(x)
                        if xp and xp.color == opp and m.from_square in chess.SquareSet(chess.between(s, x)) and VAL[xp.piece_type] > VAL[b.piece_at(s).piece_type]:
                            tag = "descubierto"
        b.pop()
        if tag: res.append((m, tag))
    return res

f = open(out, "a")
n_pos = n_sf = n_ok = 0
while time.time() - t0 < budget:
    b = random_position()
    if b is None: continue
    n_pos += 1
    ms = motifs(b)
    if not ms: continue
    # demasiados motivos = posición caótica
    tags = {t for _, t in ms}
    RARE = len(sys.argv) > 4
    if RARE and not (tags & {"defensor", "desvio", "forzada", "doble", "descubierto"}): continue
    n_sf += 1
    res = analyse(b, 9, 2)
    if not unique(res, True): continue
    if res[0][0] not in [m for m, _ in ms]: continue
    sol = solve(b)
    if not sol: continue
    tag = [t for m, t in ms if m.uci() == sol["line"][0]]
    if not tag: continue
    if RARE and tag[0] in ("mate1", "horquilla", "linea"): continue
    if rng.random() < 0.5:
        # espejo: juegan negras
        bm = b.mirror()
        mir = lambda u: chess.Move(chess.square_mirror(chess.Move.from_uci(u).from_square), chess.square_mirror(chess.Move.from_uci(u).to_square), chess.Move.from_uci(u).promotion).uci()
        sol["line"] = [mir(u) for u in sol["line"]]; sol["pv"] = [mir(u) for u in sol["pv"]]
        b = bm
    rec = dict(fen=b.fen(), last="a1a1", before=0, last_capture=False, tag=tag[0], **sol)
    f.write(json.dumps(rec) + "\n"); f.flush()
    n_ok += 1
    if n_ok % 20 == 0:
        print(f"seed {seed}: {n_pos} pos, {n_sf} sf, {n_ok} ok, {time.time()-t0:.0f}s", flush=True)
eng.quit()
print("fin", n_pos, n_sf, n_ok)
