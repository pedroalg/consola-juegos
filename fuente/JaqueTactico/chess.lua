-- Motor de ajedrez propio: reglas completas, notación en español y búsqueda alfa-beta.
local bit = require("bit")
local band, bor, bnot = bit.band, bit.bor, bit.bnot
local floor, abs = math.floor, math.abs

local C = {}
local P, N, B, R, Q, K = 1, 2, 3, 4, 5, 6
C.P, C.N, C.B, C.R, C.Q, C.K = P, N, B, R, Q, K
local VAL = { 100, 320, 330, 500, 900, 20000 }
C.VAL = VAL
C.MATE = 100000

-- Tablas precalculadas -------------------------------------------------------
local knightT, kingT, rays = {}, {}, {}
local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
for sq = 0, 63 do
  local f, r = sq % 8, floor(sq / 8)
  local kn, kg = {}, {}
  for _, d in ipairs({ { 1, 2 }, { 2, 1 }, { 2, -1 }, { 1, -2 }, { -1, -2 }, { -2, -1 }, { -2, 1 }, { -1, 2 } }) do
    local x, y = f + d[1], r + d[2]
    if x >= 0 and x < 8 and y >= 0 and y < 8 then kn[#kn + 1] = x + y * 8 end
  end
  rays[sq] = {}
  for i, d in ipairs(DIRS) do
    local x, y = f + d[1], r + d[2]
    if x >= 0 and x < 8 and y >= 0 and y < 8 then kg[#kg + 1] = x + y * 8 end
    local list = {}
    while x >= 0 and x < 8 and y >= 0 and y < 8 do
      list[#list + 1] = x + y * 8
      x, y = x + d[1], y + d[2]
    end
    rays[sq][i] = list
  end
  knightT[sq], kingT[sq] = kn, kg
end
C.rays, C.knightT, C.kingT = rays, knightT, kingT

-- Posiciones -------------------------------------------------------------------
local FENP = { p = -P, n = -N, b = -B, r = -R, q = -Q, k = -K, P = P, N = N, B = B, R = R, Q = Q, K = K }
local PFEN = {}
for k, v in pairs(FENP) do PFEN[v] = k end

C.START = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

function C.sqName(sq) return string.char(97 + sq % 8) .. (floor(sq / 8) + 1) end

function C.sqFrom(name) return (name:byte(1) - 97) + (name:byte(2) - 49) * 8 end

function C.fromFEN(fen)
  local pos = { b = {}, turn = 1, cr = 0, ep = -1, half = 0, full = 1, wk = -1, bk = -1 }
  for i = 0, 63 do pos.b[i] = 0 end
  local parts = {}
  for w in fen:gmatch("%S+") do parts[#parts + 1] = w end
  local r, f = 7, 0
  for ch in parts[1]:gmatch(".") do
    if ch == "/" then
      r, f = r - 1, 0
    elseif ch:match("%d") then
      f = f + tonumber(ch)
    else
      local p = FENP[ch]
      pos.b[f + r * 8] = p
      if p == K then pos.wk = f + r * 8 elseif p == -K then pos.bk = f + r * 8 end
      f = f + 1
    end
  end
  pos.turn = (parts[2] == "b") and -1 or 1
  local c = parts[3] or "-"
  if c:find("K") then pos.cr = pos.cr + 1 end
  if c:find("Q") then pos.cr = pos.cr + 2 end
  if c:find("k") then pos.cr = pos.cr + 4 end
  if c:find("q") then pos.cr = pos.cr + 8 end
  if parts[4] and parts[4] ~= "-" then pos.ep = C.sqFrom(parts[4]) end
  pos.half = tonumber(parts[5] or "0") or 0
  pos.full = tonumber(parts[6] or "1") or 1
  return pos
end

function C.toFEN(pos)
  local rows = {}
  for r = 7, 0, -1 do
    local s, e = "", 0
    for f = 0, 7 do
      local p = pos.b[f + r * 8]
      if p == 0 then
        e = e + 1
      else
        if e > 0 then s = s .. e; e = 0 end
        s = s .. PFEN[p]
      end
    end
    if e > 0 then s = s .. e end
    rows[#rows + 1] = s
  end
  local c = ""
  if band(pos.cr, 1) ~= 0 then c = c .. "K" end
  if band(pos.cr, 2) ~= 0 then c = c .. "Q" end
  if band(pos.cr, 4) ~= 0 then c = c .. "k" end
  if band(pos.cr, 8) ~= 0 then c = c .. "q" end
  if c == "" then c = "-" end
  return table.concat(rows, "/") .. " " .. (pos.turn == 1 and "w" or "b") .. " " .. c .. " " ..
      (pos.ep >= 0 and C.sqName(pos.ep) or "-") .. " " .. pos.half .. " " .. pos.full
end

function C.clone(pos)
  local n = { b = {}, turn = pos.turn, cr = pos.cr, ep = pos.ep, half = pos.half, full = pos.full, wk = pos.wk, bk = pos.bk }
  for i = 0, 63 do n.b[i] = pos.b[i] end
  return n
end

-- Clave para detectar repeticiones
function C.key(pos)
  local t = {}
  for i = 0, 63 do t[i + 1] = string.char(pos.b[i] + 77) end
  return table.concat(t) .. pos.turn .. pos.cr .. pos.ep
end

-- Ataques ------------------------------------------------------------------------
local function attacked(pos, sq, by)
  local b = pos.b
  local f = sq % 8
  -- peones
  local ps = sq - by * 8
  if ps >= 0 and ps < 64 then
    if f > 0 and b[ps - 1] == P * by then return true end
    if f < 7 and b[ps + 1] == P * by then return true end
  end
  local t = knightT[sq]
  local kn = N * by
  for i = 1, #t do if b[t[i]] == kn then return true end end
  t = kingT[sq]
  local kg = K * by
  for i = 1, #t do if b[t[i]] == kg then return true end end
  local rr, bb, qq = R * by, B * by, Q * by
  local rs = rays[sq]
  for d = 1, 8 do
    local ray = rs[d]
    for i = 1, #ray do
      local p = b[ray[i]]
      if p ~= 0 then
        if p == qq or (d <= 4 and p == rr) or (d > 4 and p == bb) then return true end
        break
      end
    end
  end
  return false
end
C.attacked = attacked

-- Lista de casillas desde las que el bando `by` ataca `sq`
function C.attackers(pos, sq, by)
  local b, res = pos.b, {}
  local f = sq % 8
  local ps = sq - by * 8
  if ps >= 0 and ps < 64 then
    if f > 0 and b[ps - 1] == P * by then res[#res + 1] = ps - 1 end
    if f < 7 and b[ps + 1] == P * by then res[#res + 1] = ps + 1 end
  end
  for _, s in ipairs(knightT[sq]) do if b[s] == N * by then res[#res + 1] = s end end
  for _, s in ipairs(kingT[sq]) do if b[s] == K * by then res[#res + 1] = s end end
  for d = 1, 8 do
    for _, s in ipairs(rays[sq][d]) do
      local p = b[s]
      if p ~= 0 then
        if p == Q * by or (d <= 4 and p == R * by) or (d > 4 and p == B * by) then res[#res + 1] = s end
        break
      end
    end
  end
  return res
end

function C.inCheck(pos)
  if pos.turn == 1 then return attacked(pos, pos.wk, -1) end
  return attacked(pos, pos.bk, 1)
end

-- Generación de jugadas ---------------------------------------------------------
local function addPawn(list, from, to, p, cap, turn, ep)
  local r = floor(to / 8)
  if r == 7 or r == 0 then
    for pr = Q, N, -1 do list[#list + 1] = { from = from, to = to, p = p, cap = cap, promo = pr } end
  else
    list[#list + 1] = { from = from, to = to, p = p, cap = cap, ep = ep }
  end
end

local function gen(pos, capsOnly)
  local b, turn, list = pos.b, pos.turn, {}
  for sq = 0, 63 do
    local p = b[sq]
    if p * turn > 0 then
      local t = p * turn
      if t == P then
        local f, r = sq % 8, floor(sq / 8)
        local one = sq + turn * 8
        if b[one] == 0 then
          local last = (turn == 1 and r == 6) or (turn == -1 and r == 1)
          if not capsOnly or last then
            if last and capsOnly then
              list[#list + 1] = { from = sq, to = one, p = p, cap = 0, promo = Q }
            else
              addPawn(list, sq, one, p, 0, turn)
            end
          end
          if not capsOnly and ((turn == 1 and r == 1) or (turn == -1 and r == 6)) and b[one + turn * 8] == 0 then
            list[#list + 1] = { from = sq, to = one + turn * 8, p = p, cap = 0, dbl = true }
          end
        end
        if f > 0 then
          local to = one - 1
          if b[to] * turn < 0 then addPawn(list, sq, to, p, b[to], turn)
          elseif to == pos.ep then addPawn(list, sq, to, p, -P * turn, turn, true) end
        end
        if f < 7 then
          local to = one + 1
          if b[to] * turn < 0 then addPawn(list, sq, to, p, b[to], turn)
          elseif to == pos.ep then addPawn(list, sq, to, p, -P * turn, turn, true) end
        end
      elseif t == N or t == K then
        local tb = (t == N) and knightT[sq] or kingT[sq]
        for i = 1, #tb do
          local to = tb[i]
          local c = b[to]
          if c == 0 then
            if not capsOnly then list[#list + 1] = { from = sq, to = to, p = p, cap = 0 } end
          elseif c * turn < 0 then
            list[#list + 1] = { from = sq, to = to, p = p, cap = c }
          end
        end
        if t == K and not capsOnly then
          local home = (turn == 1) and 4 or 60
          if sq == home then
            local ks, qs = (turn == 1) and 1 or 4, (turn == 1) and 2 or 8
            if band(pos.cr, ks) ~= 0 and b[home + 1] == 0 and b[home + 2] == 0 and b[home + 3] == R * turn
                and not attacked(pos, home, -turn) and not attacked(pos, home + 1, -turn) then
              list[#list + 1] = { from = sq, to = home + 2, p = p, cap = 0, castle = "k" }
            end
            if band(pos.cr, qs) ~= 0 and b[home - 1] == 0 and b[home - 2] == 0 and b[home - 3] == 0 and b[home - 4] == R * turn
                and not attacked(pos, home, -turn) and not attacked(pos, home - 1, -turn) then
              list[#list + 1] = { from = sq, to = home - 2, p = p, cap = 0, castle = "q" }
            end
          end
        end
      else
        local d1, d2 = 1, 8
        if t == B then d1 = 5 elseif t == R then d2 = 4 end
        local rs = rays[sq]
        for d = d1, d2 do
          local ray = rs[d]
          for i = 1, #ray do
            local to = ray[i]
            local c = b[to]
            if c == 0 then
              if not capsOnly then list[#list + 1] = { from = sq, to = to, p = p, cap = 0 } end
            else
              if c * turn < 0 then list[#list + 1] = { from = sq, to = to, p = p, cap = c } end
              break
            end
          end
        end
      end
    end
  end
  return list
end
C.gen = gen

local RMASK = { [0] = 2, [7] = 1, [56] = 8, [63] = 4 }

local function make(pos, m)
  local b, turn = pos.b, pos.turn
  m.u_cr, m.u_ep, m.u_half = pos.cr, pos.ep, pos.half
  local from, to = m.from, m.to
  b[from] = 0
  b[to] = m.promo and m.promo * turn or m.p
  if m.ep then b[to - turn * 8] = 0 end
  if m.castle == "k" then
    b[to + 1] = 0; b[to - 1] = R * turn
  elseif m.castle == "q" then
    b[to - 2] = 0; b[to + 1] = R * turn
  end
  if m.p == K then pos.wk = to; pos.cr = band(pos.cr, 12)
  elseif m.p == -K then pos.bk = to; pos.cr = band(pos.cr, 3) end
  local rm = RMASK[from]; if rm then pos.cr = band(pos.cr, bnot(rm)) end
  rm = RMASK[to]; if rm then pos.cr = band(pos.cr, bnot(rm)) end
  pos.ep = m.dbl and (from + to) / 2 or -1
  if m.cap ~= 0 or m.p == P or m.p == -P then pos.half = 0 else pos.half = pos.half + 1 end
  if turn == -1 then pos.full = pos.full + 1 end
  pos.turn = -turn
end

local function unmake(pos, m)
  local b = pos.b
  local turn = -pos.turn
  pos.turn = turn
  local from, to = m.from, m.to
  b[from] = m.p
  if m.ep then
    b[to] = 0; b[to - turn * 8] = m.cap
  else
    b[to] = m.cap
  end
  if m.castle == "k" then
    b[to - 1] = 0; b[to + 1] = R * turn
  elseif m.castle == "q" then
    b[to + 1] = 0; b[to - 2] = R * turn
  end
  if m.p == K then pos.wk = from elseif m.p == -K then pos.bk = from end
  pos.cr, pos.ep, pos.half = m.u_cr, m.u_ep, m.u_half
  if turn == -1 then pos.full = pos.full - 1 end
end
C.make, C.unmake = make, unmake

local function selfInCheckAfter(pos)
  -- tras make(): ¿ha quedado en jaque el bando que acaba de mover?
  if pos.turn == 1 then return attacked(pos, pos.bk, 1) end
  return attacked(pos, pos.wk, -1)
end

function C.legal(pos)
  local res = {}
  local list = gen(pos, false)
  for i = 1, #list do
    local m = list[i]
    make(pos, m)
    if not selfInCheckAfter(pos) then res[#res + 1] = m end
    unmake(pos, m)
  end
  return res
end

function C.uci(m)
  local s = C.sqName(m.from) .. C.sqName(m.to)
  if m.promo then s = s .. ({ [N] = "n", [B] = "b", [R] = "r", [Q] = "q" })[m.promo] end
  return s
end

function C.findUCI(pos, u)
  for _, m in ipairs(C.legal(pos)) do
    if C.uci(m) == u then return m end
  end
end

-- Estado de la partida: nil si sigue, o "mate" / "ahogado" / "50" / "material"
function C.status(pos, legalMoves)
  legalMoves = legalMoves or C.legal(pos)
  if #legalMoves == 0 then return C.inCheck(pos) and "mate" or "ahogado" end
  if pos.half >= 100 then return "50" end
  local minor, other = 0, 0
  for i = 0, 63 do
    local t = abs(pos.b[i])
    if t == N or t == B then minor = minor + 1 elseif t ~= 0 and t ~= K then other = other + 1 end
  end
  if other == 0 and minor <= 1 then return "material" end
  return nil
end

-- Notación algebraica en español ----------------------------------------------
local LET = { "", "C", "A", "T", "D", "R" }
C.LET = LET
C.NAMES = { "peón", "caballo", "alfil", "torre", "dama", "rey" }

function C.san(pos, m, legalMoves)
  local s
  if m.castle == "k" then s = "O-O"
  elseif m.castle == "q" then s = "O-O-O"
  else
    local t = abs(m.p)
    s = LET[t]
    if t == P then
      if m.cap ~= 0 then s = string.char(97 + m.from % 8) end
    else
      legalMoves = legalMoves or C.legal(pos)
      local sameF, sameR, amb = false, false, false
      for _, o in ipairs(legalMoves) do
        if o.p == m.p and o.to == m.to and o.from ~= m.from then
          amb = true
          if o.from % 8 == m.from % 8 then sameF = true end
          if floor(o.from / 8) == floor(m.from / 8) then sameR = true end
        end
      end
      if amb then
        if not sameF then s = s .. string.char(97 + m.from % 8)
        elseif not sameR then s = s .. (floor(m.from / 8) + 1)
        else s = s .. C.sqName(m.from) end
      end
    end
    if m.cap ~= 0 then s = s .. "x" end
    s = s .. C.sqName(m.to)
    if m.promo then s = s .. "=" .. LET[m.promo] end
  end
  make(pos, m)
  if C.inCheck(pos) then
    s = s .. ((#C.legal(pos) == 0) and "#" or "+")
  end
  unmake(pos, m)
  return s
end

-- Evaluación ------------------------------------------------------------------
-- Tablas pieza-casilla (vistas desde las blancas, fila 8 arriba)
local PST_SRC = {
  [P] = { 0, 0, 0, 0, 0, 0, 0, 0, 50, 50, 50, 50, 50, 50, 50, 50, 10, 10, 20, 30, 30, 20, 10, 10, 5, 5, 10, 25, 25, 10, 5, 5,
    0, 0, 0, 20, 20, 0, 0, 0, 5, -5, -10, 0, 0, -10, -5, 5, 5, 10, 10, -20, -20, 10, 10, 5, 0, 0, 0, 0, 0, 0, 0, 0 },
  [N] = { -50, -40, -30, -30, -30, -30, -40, -50, -40, -20, 0, 0, 0, 0, -20, -40, -30, 0, 10, 15, 15, 10, 0, -30,
    -30, 5, 15, 20, 20, 15, 5, -30, -30, 0, 15, 20, 20, 15, 0, -30, -30, 5, 10, 15, 15, 10, 5, -30,
    -40, -20, 0, 5, 5, 0, -20, -40, -50, -40, -30, -30, -30, -30, -40, -50 },
  [B] = { -20, -10, -10, -10, -10, -10, -10, -20, -10, 0, 0, 0, 0, 0, 0, -10, -10, 0, 5, 10, 10, 5, 0, -10,
    -10, 5, 5, 10, 10, 5, 5, -10, -10, 0, 10, 10, 10, 10, 0, -10, -10, 10, 10, 10, 10, 10, 10, -10,
    -10, 5, 0, 0, 0, 0, 5, -10, -20, -10, -10, -10, -10, -10, -10, -20 },
  [R] = { 0, 0, 0, 0, 0, 0, 0, 0, 5, 10, 10, 10, 10, 10, 10, 5, -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5,
    -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5, 0, 0, 0, 5, 5, 0, 0, 0 },
  [Q] = { -20, -10, -10, -5, -5, -10, -10, -20, -10, 0, 0, 0, 0, 0, 0, -10, -10, 0, 5, 5, 5, 5, 0, -10,
    -5, 0, 5, 5, 5, 5, 0, -5, 0, 0, 5, 5, 5, 5, 0, -5, -10, 5, 5, 5, 5, 5, 0, -10,
    -10, 0, 5, 0, 0, 0, 0, -10, -20, -10, -10, -5, -5, -10, -10, -20 },
  [K] = { -30, -40, -40, -50, -50, -40, -40, -30, -30, -40, -40, -50, -50, -40, -40, -30, -30, -40, -40, -50, -50, -40, -40, -30,
    -30, -40, -40, -50, -50, -40, -40, -30, -20, -30, -30, -40, -40, -30, -30, -20, -10, -20, -20, -20, -20, -20, -20, -10,
    20, 20, 0, 0, 0, 0, 20, 20, 20, 30, 10, 0, 0, 10, 30, 20 },
}
local KING_END = { -50, -40, -30, -20, -20, -30, -40, -50, -30, -20, -10, 0, 0, -10, -20, -30, -30, -10, 20, 30, 30, 20, -10, -30,
  -30, -10, 30, 40, 40, 30, -10, -30, -30, -10, 30, 40, 40, 30, -10, -30, -30, -10, 20, 30, 30, 20, -10, -30,
  -30, -30, 0, 0, 0, 0, -30, -30, -50, -30, -30, -30, -30, -30, -30, -50 }
-- pstW[t][sq] para blancas; para negras se refleja la fila
local pstW, pstB, kEndW, kEndB = {}, {}, {}, {}
for t = P, K do
  pstW[t], pstB[t] = {}, {}
  for sq = 0, 63 do
    local f, r = sq % 8, floor(sq / 8)
    pstW[t][sq] = PST_SRC[t][(7 - r) * 8 + f + 1]
    pstB[t][sq] = PST_SRC[t][r * 8 + f + 1]
  end
end
for sq = 0, 63 do
  local f, r = sq % 8, floor(sq / 8)
  kEndW[sq] = KING_END[(7 - r) * 8 + f + 1]
  kEndB[sq] = KING_END[r * 8 + f + 1]
end

local function evaluate(pos)
  local b = pos.b
  local s, heavy = 0, 0
  for sq = 0, 63 do
    local p = b[sq]
    if p ~= 0 then
      if p > 0 then
        if p ~= K then
          s = s + VAL[p] + pstW[p][sq]
          if p ~= P then heavy = heavy + VAL[p] end
        end
      else
        local t = -p
        if t ~= K then
          s = s - VAL[t] - pstB[t][sq]
          if t ~= P then heavy = heavy + VAL[t] end
        end
      end
    end
  end
  if heavy <= 2600 then
    s = s + kEndW[pos.wk] - kEndB[pos.bk]
  else
    s = s + pstW[K][pos.wk] - pstB[K][pos.bk]
  end
  return s * pos.turn
end
C.evaluate = evaluate

-- Balance de material puro (positivo = ventaja blanca), en peones
function C.material(pos)
  local s = 0
  local V = { 1, 3, 3, 5, 9, 0 }
  for sq = 0, 63 do
    local p = pos.b[sq]
    if p > 0 then s = s + V[p] elseif p < 0 then s = s - V[-p] end
  end
  return s
end

-- Búsqueda ---------------------------------------------------------------------
local S = { nodes = 0, abort = false, deadline = nil, co = false }
C.S = S
local now = (love and love.timer and love.timer.getTime) or os.clock

local function tick()
  S.nodes = S.nodes + 1
  if S.nodes % 1024 == 0 then
    if S.deadline and now() > S.deadline then S.abort = true end
    if S.co then coroutine.yield() end
  end
end

local function order(list, first)
  for i = 1, #list do
    local m = list[i]
    local sc = 0
    if m.cap ~= 0 then sc = 1000 + VAL[abs(m.cap)] * 10 - VAL[abs(m.p)] / 10 end
    if m.promo then sc = sc + 800 + m.promo end
    if first and m.from == first.from and m.to == first.to and m.promo == first.promo then sc = 1e9 end
    m.sc = sc
  end
  table.sort(list, function(a, b) return a.sc > b.sc end)
end

local function qsearch(pos, alpha, beta, qd)
  tick()
  if S.abort then return 0 end
  local stand = evaluate(pos)
  if stand >= beta then return stand end
  if stand > alpha then alpha = stand end
  if qd <= 0 then return alpha end
  local list = gen(pos, true)
  order(list)
  for i = 1, #list do
    local m = list[i]
    -- poda delta sencilla
    if stand + VAL[abs(m.cap ~= 0 and m.cap or P)] + 250 > alpha or m.promo then
      make(pos, m)
      if not selfInCheckAfter(pos) then
        local sc = -qsearch(pos, -beta, -alpha, qd - 1)
        unmake(pos, m)
        if sc >= beta then return sc end
        if sc > alpha then alpha = sc end
      else
        unmake(pos, m)
      end
    end
  end
  return alpha
end

local function negamax(pos, depth, alpha, beta, ply, first)
  tick()
  if S.abort then return 0 end
  local check = C.inCheck(pos)
  if check and ply < 12 then depth = depth + 1 end
  if depth <= 0 then return qsearch(pos, alpha, beta, 6) end
  if ply > 0 and pos.half >= 100 then return 0 end
  local list = gen(pos, false)
  order(list, first)
  local best, bestM, nlegal = -1e9, nil, 0
  for i = 1, #list do
    local m = list[i]
    make(pos, m)
    if selfInCheckAfter(pos) then
      unmake(pos, m)
    else
      nlegal = nlegal + 1
      local sc = -negamax(pos, depth - 1, -beta, -alpha, ply + 1)
      unmake(pos, m)
      if S.abort then return 0 end
      if sc > best then best, bestM = sc, m end
      if sc > alpha then alpha = sc end
      if alpha >= beta then break end
    end
  end
  if nlegal == 0 then
    if check then return -C.MATE + ply end
    return 0
  end
  return best, bestM
end

-- Busca la mejor jugada. opts: depth, time (segundos), co (dentro de corrutina)
-- Devuelve jugada, puntuación (centipeones, desde el bando que mueve) y profundidad alcanzada.
function C.search(pos0, opts)
  local pos = C.clone(pos0)
  S.nodes, S.abort, S.co = 0, false, opts.co or false
  S.deadline = opts.time and (now() + opts.time) or nil
  local bestM, bestS, reached = nil, 0, 0
  for d = 1, opts.depth or 3 do
    local sc, m = negamax(pos, d, -1e9, 1e9, 0, bestM)
    if S.abort then
      if d == 1 then S.abort = false; S.deadline = nil; sc, m = negamax(pos, 1, -1e9, 1e9, 0) else break end
    end
    if m then bestM, bestS, reached = m, sc, d end
    if abs(sc) > C.MATE - 100 then break end
  end
  S.co = false
  return bestM, bestS, reached
end

-- Puntúa todas las jugadas legales (para niveles fáciles con variedad). Devuelve lista {m=, sc=} ordenada.
function C.scoreAll(pos0, depth, co)
  local pos = C.clone(pos0)
  S.nodes, S.abort, S.co, S.deadline = 0, false, co or false, nil
  local res = {}
  for _, m in ipairs(C.legal(pos)) do
    make(pos, m)
    local sc = -negamax(pos, depth - 1, -1e9, 1e9, 1)
    unmake(pos, m)
    res[#res + 1] = { m = m, sc = sc }
  end
  table.sort(res, function(a, b) return a.sc > b.sc end)
  S.co = false
  return res
end

-- Evaluación "tranquila" de la posición (tras resolver capturas), desde el bando que mueve
function C.quiet(pos0)
  local pos = C.clone(pos0)
  S.nodes, S.abort, S.co, S.deadline = 0, false, false, nil
  return qsearch(pos, -1e9, 1e9, 6)
end

-- Perft para pruebas
function C.perft(pos, d)
  if d == 0 then return 1 end
  local n = 0
  local list = gen(pos, false)
  for i = 1, #list do
    local m = list[i]
    make(pos, m)
    if not selfInCheckAfter(pos) then n = n + C.perft(pos, d - 1) end
    unmake(pos, m)
  end
  return n
end

return C
