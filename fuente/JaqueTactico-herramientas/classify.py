#!/usr/bin/env python3
"""Clasifica los candidatos por tema táctico y escribe una explicación en español."""
import sys, json, glob
import chess

VAL = {chess.PAWN: 1, chess.KNIGHT: 3, chess.BISHOP: 3, chess.ROOK: 5, chess.QUEEN: 9, chess.KING: 100}
ART = {chess.PAWN: "el peón", chess.KNIGHT: "el caballo", chess.BISHOP: "el alfil", chess.ROOK: "la torre",
       chess.QUEEN: "la dama", chess.KING: "el rey"}
AL = {chess.PAWN: "al peón", chess.KNIGHT: "al caballo", chess.BISHOP: "al alfil", chess.ROOK: "a la torre",
      chess.QUEEN: "a la dama", chess.KING: "al rey"}
DEL = {chess.PAWN: "del peón", chess.KNIGHT: "del caballo", chess.BISHOP: "del alfil", chess.ROOK: "de la torre",
       chess.QUEEN: "de la dama", chess.KING: "del rey"}
N = chess.square_name

def cap(s): return s[0].upper() + s[1:]

def ray_behind(board, src, mid):
    """primera pieza detrás de `mid` vista desde `src` en la misma línea"""
    df = chess.square_file(mid) - chess.square_file(src)
    dr = chess.square_rank(mid) - chess.square_rank(src)
    sf = (df > 0) - (df < 0); sr = (dr > 0) - (dr < 0)
    f, r = chess.square_file(mid) + sf, chess.square_rank(mid) + sr
    while 0 <= f < 8 and 0 <= r < 8:
        sq = chess.square(f, r)
        if board.piece_at(sq):
            return sq
        f += sf; r += sr
    return None

def classify(rec):
    b0 = chess.Board(rec["fen"])
    line = [chess.Move.from_uci(u) for u in rec["line"]]
    pv = [chess.Move.from_uci(u) for u in rec["pv"]]
    # pv debe empezar igual que line
    if [m.uci() for m in pv[:len(line)]] != rec["line"]:
        pv = line[:]
    me, opp = b0.turn, not b0.turn
    m1 = line[0]
    if rec.get("last_capture") and b0.is_capture(m1) and m1.to_square == chess.Move.from_uci(rec["last"]).to_square:
        return None  # recaptura trivial
    nsol = (len(line) + 1) // 2
    mover = b0.piece_at(m1.from_square).piece_type
    cap1 = b0.piece_at(m1.to_square)
    b1 = b0.copy(); b1.push(m1)
    t = m1.to_square
    # tablero final de la línea
    bf = b0.copy()
    for m in line: bf.push(m)
    is_mate = bf.is_checkmate()
    pv1 = pv[1] if len(pv) > 1 else None
    pv2 = pv[2] if len(pv) > 2 else None
    b2 = None
    if pv1 and pv2:
        b2 = b1.copy(); b2.push(pv1)   # posición antes de pv2
        if pv2 not in b2.legal_moves: pv2 = None

    out = dict(theme=None, expl="", marks=[])
    def done(theme, expl, marks=()):
        out["theme"] = theme; out["expl"] = expl; out["marks"] = [N(s) for s in marks]
        return out

    checkers = list(b1.checkers())
    # --- jaque doble
    if len(checkers) == 2:
        a, c = [b1.piece_at(s).piece_type for s in checkers]
        return done("doble", f"Jaque doble: dan jaque a la vez {ART[a]} de {N(checkers[0])} y {ART[c]} de {N(checkers[1])}. "
                    "Contra un jaque doble no vale capturar ni tapar: el rey está obligado a moverse.", checkers)
    # --- mate del pasillo
    if is_mate:
        ksq = bf.king(opp)
        back = 7 if opp == chess.BLACK else 0
        chk = list(bf.checkers())
        if chess.square_rank(ksq) == back and len(chk) == 1 and bf.piece_at(chk[0]).piece_type in (chess.ROOK, chess.QUEEN) \
                and chess.square_rank(chk[0]) == back:
            fr = back + (-1 if opp == chess.BLACK else 1)
            front = [chess.square(f, fr) for f in range(max(0, chess.square_file(ksq) - 1), min(7, chess.square_file(ksq) + 1) + 1)]
            if all(bf.piece_at(s) and bf.piece_at(s).color == opp for s in front):
                return done("pasillo", f"Mate del pasillo: el rey de {N(ksq)} está encerrado por sus propias piezas y "
                            f"{ART[bf.piece_at(chk[0]).piece_type]} le da mate por la última fila.", [ksq] + front)
    # --- jaque / ataque descubierto
    if len(checkers) == 1 and checkers[0] != t and not b0.is_castling(m1) and not b0.is_en_passant(m1):
        s = checkers[0]
        extra = ""
        if pv2 and b2.piece_at(pv2.from_square) and pv2.from_square == t and b2.is_capture(pv2):
            x = b2.piece_at(pv2.to_square)
            if x: extra = f" Mientras el rival atiende el jaque, {ART[mover]} captura {ART[x.piece_type]} de {N(pv2.to_square)}."
        if is_mate: extra = " Y además es mate."
        return done("descubierto", f"Jaque descubierto: al apartarse {ART[mover]}, {ART[b1.piece_at(s).piece_type]} de {N(s)} "
                    f"da jaque." + extra, [s, t])
    if pv2 and b2.is_capture(pv2) and pv2.from_square != t and not is_mate:
        s = pv2.from_square; x = pv2.to_square
        sp = b1.piece_at(s); xp = b1.piece_at(x)
        if sp and xp and sp.piece_type in (chess.BISHOP, chess.ROOK, chess.QUEEN) and xp.color == opp \
                and m1.from_square in chess.SquareSet(chess.between(s, x)) and x in b1.attacks(s) \
                and (VAL[xp.piece_type] > VAL[sp.piece_type] or not b1.is_attacked_by(opp, x)) \
                and (b1.is_check() or any(b1.piece_at(q) and b1.piece_at(q).color == opp and VAL[b1.piece_at(q).piece_type] >= 3 for q in b1.attacks(t))):
            return done("descubierto", f"Ataque descubierto: {ART[mover]} se aparta con una amenaza y destapa "
                        f"{ART[sp.piece_type]} de {N(s)}, que ataca {AL[xp.piece_type]} de {N(x)}. El rival no puede parar las dos cosas.", [s, x, t])
    # --- mates
    if is_mate:
        if nsol == 1:
            return done("mate1", "Mate en una jugada: el rey está en jaque, no tiene casillas y nadie puede capturar ni tapar.", [bf.king(opp)])
        if nsol == 2:
            return done("mate2", "Mate en dos: la primera jugada es forzante y deja al rival sin defensa contra el mate.", [bf.king(opp)])
        return done("mate3", "Mate en tres: una secuencia de jugadas forzantes hasta el mate.", [bf.king(opp)])

    # --- horquilla
    if pv2 and pv2.from_square == t and b2.is_capture(pv2) and b2.piece_at(t) and b2.piece_at(t).color == me:
        targets = []
        for q in b1.attacks(t):
            p = b1.piece_at(q)
            if p and p.color == opp:
                if p.piece_type == chess.KING or VAL[p.piece_type] > VAL[mover] or (VAL[p.piece_type] >= 3 and not b1.is_attacked_by(opp, q)):
                    targets.append(q)
        if len(targets) >= 2 and pv2.to_square in targets and not (mover in (chess.BISHOP, chess.ROOK, chess.QUEEN) and False):
            # que no sea en realidad una enfilada (dos piezas en la misma línea)
            names = " y ".join([", ".join(f"{AL[b1.piece_at(q).piece_type]} de {N(q)}" for q in targets[:-1]), f"{AL[b1.piece_at(targets[-1]).piece_type]} de {N(targets[-1])}"]) if len(targets) > 1 else ""
            return done("horquilla", f"Horquilla: {ART[mover]} en {N(t)} ataca a la vez {names}. El rival solo puede salvar una.", [t] + targets)

    # --- enfilada y clavada (creadas con la jugada)
    if mover in (chess.BISHOP, chess.ROOK, chess.QUEEN):
        for x in b1.attacks(t):
            xp = b1.piece_at(x)
            if not xp or xp.color != opp: continue
            y = ray_behind(b1, t, x)
            if y is None: continue
            yp = b1.piece_at(y)
            if yp.color != opp: continue
            # enfilada: delante la pieza valiosa, detrás la que cae
            if (xp.piece_type == chess.KING or VAL[xp.piece_type] > VAL[yp.piece_type]) and pv2 and pv2.from_square == t and pv2.to_square == y \
                    and yp.piece_type != chess.KING:
                return done("enfilada", f"Enfilada: {ART[mover]} ataca {AL[xp.piece_type]} de {N(x)}; cuando se aparte, "
                            f"cae {ART[yp.piece_type]} de {N(y)}, que estaba detrás en la misma línea.", [t, x, y])
            # clavada: delante la pieza de menos valor, que acaba cayendo
            if yp.piece_type == chess.KING and xp.piece_type != chess.PAWN:
                later = [m for i, m in enumerate(pv[2:7:2])]
                bb = b1.copy(); hit = False
                for i, m in enumerate(pv[1:7]):
                    if m not in bb.legal_moves: break
                    if i % 2 == 1 and m.to_square == x and bb.piece_at(x) and bb.piece_at(x).color == opp and bb.piece_at(x).piece_type == xp.piece_type:
                        hit = True; break
                    bb.push(m)
                if hit:
                    kind = "no puede moverse porque dejaría a su rey en jaque" if yp.piece_type == chess.KING else f"no debe moverse porque detrás está {ART[yp.piece_type]}"
                    return done("clavada", f"Clavada: {ART[xp.piece_type]} de {N(x)} queda clavado contra {ART[yp.piece_type]} de {N(y)}: {kind}. Una pieza clavada es una pieza que se puede ganar.".replace("la torre de " + N(x) + " queda clavado", "la torre de " + N(x) + " queda clavada").replace("la dama de " + N(x) + " queda clavado", "la dama de " + N(x) + " queda clavada"), [t, x, y])

    # --- aprovechar una clavada ya existente
    if cap1 and b1.attackers(opp, t):
        can_retake = any(m.to_square == t for m in b1.legal_moves)
        if not can_retake:
            pinned = [s for s in b1.attackers(opp, t) if b1.is_pinned(opp, s)]
            if pinned and not b1.is_check():
                s = pinned[0]
                return done("clavada", f"Aprovecha la clavada: {ART[b1.piece_at(s).piece_type]} de {N(s)} parece defender {N(t)}, "
                            f"pero está clavado contra su rey y no puede recapturar.".replace("la torre de " + N(s) + " parece defender " + N(t) + ", pero está clavado", "la torre de " + N(s) + " parece defender " + N(t) + ", pero está clavada").replace("la dama de " + N(s) + " parece defender " + N(t) + ", pero está clavado", "la dama de " + N(s) + " parece defender " + N(t) + ", pero está clavada"), [t, s, b1.king(opp)])
    if not cap1 and pv2 and b2.is_capture(pv2):
        x = pv2.to_square
        if x in b1.attacks(t) and b0.piece_at(x) and b0.piece_at(x).color == opp and b0.is_pinned(opp, x) and b2.piece_at(x) == b0.piece_at(x) \
                and b0.piece_at(x).piece_type != chess.PAWN and VAL[mover] < VAL[b0.piece_at(x).piece_type]:
            xp = b0.piece_at(x)
            fem = xp.piece_type in (chess.ROOK, chess.QUEEN)
            return done("clavada", f"Aprovecha la clavada: {ART[xp.piece_type]} de {N(x)} está clavad{'a' if fem else 'o'} contra su rey y no puede huir. "
                        f"Atácal{'a' if fem else 'o'} con una pieza de menos valor y caerá.", [t, x, b0.king(opp)])

    # --- eliminar al defensor / desviación / atracción (según la variante principal)
    if pv1 and pv2:
        x = pv2.to_square
        xp0 = b0.piece_at(x)
        b3 = b2.copy(); b3.push(pv2)
        capv = VAL[cap1.piece_type] if cap1 else 0
        retake = pv1.to_square == t
        same = xp0 is not None and xp0.color == opp and b2.piece_at(x) == xp0 and x != t and b2.is_capture(pv2)
        if same:
            taker = b2.piece_at(pv2.from_square).piece_type
            free = (not b2.is_attacked_by(opp, x)) or VAL[xp0.piece_type] > VAL[taker]
            gain = capv + VAL[xp0.piece_type] - (VAL[mover] if retake else 0)
            if cap1 and t in b0.attackers(opp, x) and free and gain >= 2 and VAL[xp0.piece_type] >= 3:
                return done("defensor", f"Eliminar al defensor: {ART[cap1.piece_type]} de {N(t)} era quien defendía {AL[xp0.piece_type]} de {N(x)}. "
                            f"Una vez eliminado el defensor, esa pieza se queda sin protección y cae.", [t, x])
            if retake:
                d = pv1.from_square; dp = b1.piece_at(d)
                if d in b0.attackers(opp, x) and free and gain >= 2:
                    return done("desviacion", f"Desviación: al capturar en {N(t)}, {ART[dp.piece_type]} de {N(d)} abandona la defensa "
                                f"{DEL[xp0.piece_type]} de {N(x)}, que cae a continuación.", [t, d, x])
            elif b1.is_check() and b1.piece_at(pv1.from_square).piece_type == chess.KING and pv1.from_square in b0.attackers(opp, x) and free \
                    and VAL[xp0.piece_type] >= 3 and pv2.from_square != t:
                return done("desviacion", f"Desviación: el jaque obliga al rey a alejarse de {N(pv1.from_square)} y dejar sin defensa "
                            f"{AL[xp0.piece_type]} de {N(x)}.", [t, pv1.from_square, x])
        if retake and VAL[mover] > capv:
            d = pv1.from_square; dp = b1.piece_at(d)
            if b3.is_checkmate() and dp.piece_type != chess.KING and d in b0.attackers(opp, x):
                return done("desviacion", f"Desviación: el sacrificio aparta {AL[dp.piece_type]} de {N(d)}, que vigilaba la casilla {N(x)}. Sin esa defensa hay mate.", [t, d, x])
            if dp.piece_type == chess.KING and b3.is_check() and len(pv) > 4:
                return done("desviacion", f"Atracción: el sacrificio en {N(t)} arrastra al rey a una casilla donde le espera un jaque que gana material.", [t, pv2.to_square])
            if dp.piece_type == chess.QUEEN and b3.is_check() and t in b3.attacks(pv2.to_square):
                return done("desviacion", f"Atracción: el sacrificio en {N(t)} arrastra a la dama a una casilla donde cae en una horquilla.", [t, pv2.to_square])

    # --- pieza colgada
    if cap1 and nsol == 1:
        if not b1.is_attacked_by(opp, t):
            return done("colgada", f"Pieza colgada: {ART[cap1.piece_type]} de {N(t)} no tenía ningún defensor. Se captura gratis.", [t])
        if VAL[cap1.piece_type] > VAL[mover]:
            return done("colgada", f"Buen cambio: capturas {ART[cap1.piece_type]} ({VAL[cap1.piece_type]} puntos) con {ART[mover]} "
                        f"({VAL[mover]}). Aunque te recapturen, sales ganando.", [t])
    return done("otros", "", [])

def main():
    recs = {}
    for fn in sys.argv[1:]:
        for ln in open(fn):
            try: r = json.loads(ln)
            except Exception: continue
            recs[r["fen"]] = r
    res = []
    for r in recs.values():
        c = classify(r)
        if not c: continue
        b = chess.Board(r["fen"])
        r2 = dict(fen=r["fen"], line=r["line"], pv=r["pv"], score=r["score"], mate=r["mate"], **c)
        r2["npieces"] = len(b.piece_map())
        r2["nsol"] = (len(r["line"]) + 1) // 2
        r2["tag"] = r.get("tag", "partida")
        res.append(r2)
    from collections import Counter
    print(Counter(x["theme"] for x in res), file=sys.stderr)
    json.dump(res, sys.stdout, ensure_ascii=False)

main()
