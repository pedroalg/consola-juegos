-- Golazo · simulación del partido (arcade, rápido).
-- Unidades en metros y segundos. x: largo del campo (-HL..HL), y: ancho (-HW..HW), z: altura.
-- Cada equipo ataca hacia tm.dir (+1 = derecha). En el descanso se cambian los lados.
local M = {}
local HL, HW = 50, 32
local GOAL, GH = 3.8, 2.44
local BOXL, BOXW = 16.5, 20.2
local SMALLL, SMALLW = 5.5, 9.2
M.HL, M.HW, M.GOAL, M.GH, M.BOXL, M.BOXW, M.SMALLL, M.SMALLW = HL, HW, GOAL, GH, BOXL, BOXW, SMALLL, SMALLW

local RUN = 9.0          -- velocidad de carrera (m/s)
local GRAV = 11          -- algo más que la real: balones vivos
local sqrt, abs, min, max, floor = math.sqrt, math.abs, math.min, math.max, math.floor
local cos, sin, atan2 = math.cos, math.sin, math.atan2 or math.atan
local rnd = love.math.random
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function len(x, y) return sqrt(x*x + y*y) end
local function norm(x, y) local l = sqrt(x*x + y*y) if l < 1e-6 then return 0, 0, 0 end return x/l, y/l, l end
local function sgn(v) return v < 0 and -1 or 1 end
local function ev(m, name, a, b) m.events[#m.events+1] = {name, a, b} end
M.clamp, M.norm, M.len = clamp, norm, len

-- Formaciones: por puesto {profundidad 0 (propia portería) .. 1 (rival), lateral -1..1, papel, marcas}.
-- Los puestos 10 y 11 son siempre los de arriba (sacan de centro). Papeles: gk, fb lateral, cb central, cm medio, wing extremo, st delantero.
-- pivot = medio que apoya por detrás; inter = medio que se ofrece por delante; am = mediapunta.
local GK, FBL, FBR, CBL, CBR = {0, 0, 'gk'}, {.20, -.72, 'fb'}, {.20, .72, 'fb'}, {.16, -.24, 'cb'}, {.16, .24, 'cb'}
local FORMS = {
  ['4-4-2'] = {GK, FBL, CBL, CBR, FBR, {.42, -.76, 'wing'}, {.37, -.22, 'cm', pivot=true}, {.37, .22, 'cm', inter=true}, {.42, .76, 'wing'},
    {.62, -.20, 'st'}, {.60, .24, 'st'}},
  ['4-3-3'] = {GK, FBL, CBL, CBR, FBR, {.47, -.78, 'wing'}, {.33, 0, 'cm', pivot=true}, {.40, -.30, 'cm', inter=true}, {.40, .30, 'cm', inter=true},
    {.63, 0, 'st'}, {.47, .78, 'wing'}},
  ['5-3-2'] = {GK, {.25, -.82, 'fb'}, {.15, -.30, 'cb'}, {.15, .30, 'cb'}, {.25, .82, 'fb'}, {.40, -.34, 'cm', inter=true}, {.14, 0, 'cb'},
    {.35, 0, 'cm', pivot=true}, {.40, .34, 'cm', inter=true}, {.62, -.20, 'st'}, {.60, .24, 'st'}},
  ['4-2-3-1'] = {GK, FBL, CBL, CBR, FBR, {.47, -.76, 'wing'}, {.33, -.20, 'cm', pivot=true}, {.33, .20, 'cm', pivot=true}, {.47, .76, 'wing'},
    {.64, 0, 'st'}, {.50, 0, 'cm', inter=true, am=true}},
}
M.FORMS = FORMS
M.FORM_NAMES = {'4-4-2', '4-3-3', '4-2-3-1', '5-3-2'}
-- Actitud: push = metros que adelanta o retrasa el bloque; press = cuántos van a por el poseedor; runs = umbral de desmarque
local STYLES = {
  defensivo   = {push=-5, press=1, runs=1.15},
  equilibrado = {push=0,  press=2, runs=.95},
  ofensivo    = {push=5,  press=2, runs=.75, high=true},
}
M.STYLES = STYLES
M.STYLE_NAMES = {'defensivo', 'equilibrado', 'ofensivo'}
M.AIM_IN = {.75, .95, 1.1, 1}      -- al apuntar: margen con el palo (colocado, fuerte) y ajuste de la rosca
M.PLACED = .42            -- por debajo de esta carga el tiro es colocado

-- cambia la táctica de un equipo (también a mitad de partido)
function M.setTactics(tm, form, style)
  tm.formName = FORMS[form] and form or tm.formName or '4-4-2'
  tm.styleName = STYLES[style] and style or tm.styleName or 'equilibrado'
  tm.form, tm.style = FORMS[tm.formName], STYLES[tm.styleName]
  for j, p in ipairs(tm.players) do
    local f = tm.form[j]
    p.f, p.role, p.pivot, p.inter, p.am = f, f[3], f.pivot, f.inter, f.am
    p.run = nil
  end
end

local NUMS = {1, 2, 4, 5, 3, 7, 6, 8, 11, 9, 10}
local SKINS = {{.98, .82, .68}, {.93, .73, .57}, {.80, .58, .42}, {.60, .40, .28}, {.42, .28, .20}}
local LSKIN = {{.97, .80, .66}, {.85, .64, .46}, {.62, .42, .28}, {.40, .27, .19}}
local LHAIR = {n={.08, .07, .07}, c={.30, .19, .11}, r={.86, .70, .36}, p={.72, .34, .16}, g={.62, .62, .62}, b={.93, .88, .68}, z={.25, .5, .85}}
local ANIMT = {'volleyA', 'bikeA', 'planchaA', 'smotherA', 'catchA', 'tumbleA', 'protestT', 'askA'}
local STYLE_LAYER = {a='afro', m='long', x='long', t='tail', o='bun', n='bun', u='quiff', v='quiff'}
local FADE = {f=true, v=true, n=true}
-- 3.26: el pelo corto se reparte entre corto, degradado, tupé y tupé con degradado; el moño, a veces con los lados rapados
local function vary(st, h)
  if st == 'c' then return ({'c', 'f', 'u', 'v', 'f', 'c', 'v', 'f', 'u', 'c', 'f'})[h % 11 + 1] end
  if st == 'o' and h % 2 == 0 then return 'n' end
  return st
end
local HAIRS = {{.14, .09, .06}, {.32, .2, .1}, {.07, .07, .08}, {.78, .6, .3}, {.5, .32, .16}}

---------------------------------------------------------------- creación
function M.new(o)
  local Teams = o.teamsMod
  local m = {clock=0, half=1, halfLen=o.halfLen or 120, diff=o.diff or 2, score={0, 0}, events={},
    phase='play', phaseT=0, t=0, demo=o.demo, traj={}, shake=0,
    rain=o.rain, assist=o.assist or 2, rules={fouls=o.fouls ~= false, offside=o.offside ~= false, shootout=o.shootout}, cards={}, foulN={0, 0}}
  m.ball = {x=0, y=0, z=0, vx=0, vy=0, vz=0, curl=0, owner=nil, hold=false, rot=0, lastTeam=nil, after=nil}
  m.teams = {}
  local awayKit = o.away.home
  if Teams and Teams.clash(o.home.home, o.away.home) then awayKit = o.away.away end
  for i = 1, 2 do
    local def = i == 1 and o.home or o.away
    local human = o.humans and o.humans[i]
    local tm = {id=i, def=def, kit=i == 1 and def.home or awayKit, gkit=def.gkit, dir=i == 1 and 1 or -1,
      human=human, players={}, switchCd=0, ctrl=nil, charge=nil, assist=o.assist or 2}
    local cpuMul = ({.86, .95, 1.01})[m.diff]
    tm.react = human and .2 or ({.42, .26, .15})[m.diff]
    tm.aimErr = human and 1 or ({2.6, 1.7, 1.0})[m.diff]
    tm.steal = human and 3.4 or ({.25, .42, .65})[m.diff]
    tm.slideRate = human and 0 or ({.25, .6, 1.0})[m.diff]
    tm.saveSkill = ({human and .85 or .72, human and .86 or .82, human and .88 or .9})[m.diff]
    tm.gkReact = ({human and .14 or .26, human and .16 or .19, human and .18 or .13})[m.diff]
    for j = 1, 11 do
      local h = (i*37 + j*13) % 17
      local p = {team=tm, idx=j, gk=(j == 1), num=NUMS[j], x=0, y=0, vx=0, vy=0, tvx=0, tvy=0,
        fx=tm.dir, fy=0, anim=rnd()*6, kcd=0, stun=0, slide=0, down=0, dive=0, diveDir=0, holdT=0, decide=rnd()*.3,
        skin=SKINS[h % #SKINS + 1], hair=HAIRS[(h*7) % #HAIRS + 1], aimx=0, aimy=0}
      local lk = def.looks and def.looks[j]
      if lk and LSKIN[lk.skin] then
        p.skin = LSKIN[lk.skin]
        if lk.hair == 'k' then p.hair = {p.skin[1]*.72, p.skin[2]*.7, p.skin[3]*.7} else
          -- 3.26: cada uno con su tono (castaño oscuro, medio, claro...) para que no parezcan todos el mismo
          local c = LHAIR[lk.hair] or LHAIR.c
          local v = ({.6, .8, 1, 1.25, 1.5, .9, 1.12})[(i*17 + j*31) % 7 + 1]
          if lk.hair ~= 'c' then v = 1 + (v - 1)*.3 end
          p.hair = {min(1, c[1]*v), min(1, c[2]*v*(v > 1.2 and 1.06 or 1)), min(1, c[3]*v)}
        end
      end
      -- ritmo propio (1..5): de liga.lua, o según el puesto con algo de variación
      p.pace = def.pace and def.pace[j] or clamp(({gk=2, cb=3, fb=4, cm=3, wing=4, st=4})[FORMS['4-4-2'][j][3]] + (h % 3 - 1), 1, 5)
      p.base = RUN*(human and 1 or cpuMul)*(.95 + def.stars*.012)*(.895 + p.pace*.035)
      p.speed, p.acc, p.sta, p.dist, p.tired = p.base, 34 + p.pace*7, 1, 0, 0
      -- cada uno con su cuerpo y su manera de correr: altura, anchura y cadencia de zancada
      local h2 = (i*53 + j*29) % 11
      local rl = FORMS['4-4-2'][j][3]
      -- rasgos: peinado, barba, talla y complexión (de liga.lua, o repartidos según el puesto si no hay datos)
      local code = def.traits and def.traits[j]
      if not code or #code < 4 then
        local h3 = (i*61 + j*23 + #(def.short or '')*7) % 40
        local st = h3 < 20 and 'c' or (h3 < 25 and 'k' or (h3 < 27 and 'q' or (h3 < 31 and 'a' or (h3 < 34 and 'm' or (h3 < 36 and 't' or (h3 < 38 and 'o' or 'i'))))))
        local tl = clamp(({gk=4, cb=4, fb=2, cm=3, wing=2, st=3})[rl] + (h2 % 3 - 1), 1, 5)
        code = st .. ((h2*7) % 5 < 2 and 'b' or '-') .. tl .. (1 + (h2*3) % 3)
      end
      local st = vary(code:sub(1, 1), i*37 + j*13 + #(p.name or '')*5)
      p.look = {style=STYLE_LAYER[st], fade=FADE[st] or (st == 'i' and j % 2 == 0), beard=code:sub(2, 2) == 'b', band=(st == 'i' or st == 'x'), bald=(st == 'q')}
      if st == 'k' then p.hair = {p.skin[1]*.72, p.skin[2]*.7, p.skin[3]*.7} end
      p.hs = ({.93, .965, 1.0, 1.035, 1.075})[tonumber(code:sub(3, 3)) or 3] or 1
      p.ws = ({.93, 1.0, 1.08})[tonumber(code:sub(4, 4)) or 2] or 1
      p.hs = p.hs + ((h2 % 3) - 1)*.008
      p.cad = .9 + ((h2*5) % 9)*.025 + (1 - p.hs)*.8
      -- atributos: tiro, pase, regate, entrada (1..5) y pie bueno
      local ac = def.attrs and def.attrs[j]
      if not ac or #ac < 5 then
        local bs = ({gk='1312', fb='2334', cb='2324', cm='3433', wing='3342', st='4322'})[rl]
        local k2 = (h2 % 4) + 1
        ac = bs:sub(1, k2 - 1) .. min(5, tonumber(bs:sub(k2, k2)) + ((h2 % 3 == 0 and not (rl == 'gk')) and 1 or 0)) .. bs:sub(k2 + 1) .. ((j == 2 or h2 == 7) and 'z' or 'd')
      end
      M.setAttrs(p, ac)
      p.name = def.players and def.players[j] or ('Nº ' .. NUMS[j])
      if p.gk then p.base = p.base*.96; p.speed = p.base end
      tm.players[j] = p
    end
    -- banquillo: cinco suplentes con sus rasgos, y cinco cambios
    tm.bench, tm.subsLeft, tm.subLog = {}, 5, {}
    for k, bd in ipairs(def.bench or {}) do
      local hb = (i*31 + k*17 + #bd.name*5) % 23
      local at = ({d='2324', m='3433', a='4332'})[bd.role]
      local up = hb % 4 + 1
      at = at:sub(1, up - 1) .. min(5, tonumber(at:sub(up, up)) + (hb % 2)) .. at:sub(up + 1) .. (hb % 6 == 0 and 'z' or 'd')
      local sk = SKINS[hb % #SKINS + 1]
      local st = hb < 12 and 'c' or (hb < 15 and 'k' or (hb < 17 and 'a' or (hb < 19 and 'm' or (hb < 21 and 't' or 'q'))))
      tm.bench[k] = {name=bd.name, role=bd.role, num=11 + k, attrs=at, pace=clamp(({d=3, m=3, a=4})[bd.role] + hb % 3 - 1, 1, 5),
        skin=sk, hair=HAIRS[(hb*3) % #HAIRS + 1], traits=st .. (hb % 3 == 0 and 'b' or '-') .. clamp(({d=4, m=3, a=3})[bd.role] + hb % 3 - 1, 1, 5) .. (1 + hb % 3)}
    end
    tm.cpuMul, tm.isHuman = cpuMul, human
    local tc = o.tactics and o.tactics[i] or {}
    M.setTactics(tm, tc.form or def.form, tc.style or def.style)
    tm.baseStyle = tm.styleName
    m.teams[i] = tm
  end
  for _, tm in ipairs(m.teams) do tm.opp = m.teams[3 - tm.id] end
  m.all = {}
  for _, tm in ipairs(m.teams) do for _, p in ipairs(tm.players) do m.all[#m.all+1] = p end end
  -- árbitro: sigue el juego de cerca y enseña las tarjetas. No toca el balón ni estorba (no está en m.all).
  local rk = {shirt={.78, .95, .2}, second={.1, .1, .12}, shorts={.08, .08, .1}, socks={.08, .08, .1}, pattern='solid'}
  for _, tm in ipairs(m.teams) do
    local c = tm.kit.shirt
    if abs(c[1] - rk.shirt[1]) + abs(c[2] - rk.shirt[2]) + abs(c[3] - rk.shirt[3]) < .7 then rk.shirt = {.95, .3, .6} end
  end
  m.ref = {ref=true, idx=0, x=-6, y=-10, vx=0, vy=0, fx=1, fy=0, anim=0, stun=0, slide=0, down=0, dive=0, kcd=0, base=7.5,
    hs=1, ws=1, skin=SKINS[2], hair=HAIRS[1], team={id=0, dir=1, players={}, opp={players={}}, kit=rk, gkit=rk}}
  m.everyone = {}
  for i, p in ipairs(m.all) do m.everyone[i] = p end
  m.everyone[#m.everyone+1] = m.ref
  M.kickoff(m, 1, true)
  return m
end

---------------------------------------------------------------- utilidades
-- atributos del jugador a partir de su código ('4352d'); k* = desviación respecto a la media (-2..2)
function M.setAttrs(p, code)
  local function n(i) return clamp(tonumber(code:sub(i, i)) or 3, 1, 5) end
  p.at = {sh=n(1), pa=n(2), dr=n(3), ta=n(4)}
  p.foot = code:sub(5, 5) == 'z' and 'L' or 'R'
  p.acode = code
end
-- ¿golpea con la pierna mala? (el balón va hacia el lado de su pie malo, abriendo el cuerpo)
local function weakSide(p, dx, dy)
  local side = dx*(-p.fy) + dy*p.fx          -- > 0: hacia su derecha
  if p.foot == 'L' then return side < -.35 end
  return side > .35
end

-- cambio: el suplente ocupa el sitio (y el puesto) del que sale, con las piernas frescas
function M.substitute(m, tm, idx, bi)
  local p, s = tm.players[idx], tm.bench[bi]
  if not p or not s or s.used or p.off or p.gk or tm.subsLeft <= 0 then return false end
  s.used = true; tm.subsLeft = tm.subsLeft - 1
  tm.subLog[#tm.subLog+1] = {out=p.name, inn=s.name, min=M.minute(m)}
  p.name, p.num, p.pace, p.skin, p.hair, p.yellow = s.name, s.num, s.pace, s.skin, s.hair, nil
  p.base = RUN*(tm.isHuman and 1 or tm.cpuMul)*(.95 + tm.def.stars*.012)*(.895 + p.pace*.035)
  p.speed, p.acc, p.sta, p.dist, p.tired = p.base, 34 + p.pace*7, 1, 0, 0
  M.setAttrs(p, s.attrs)
  local code = s.traits
  local st = vary(code:sub(1, 1), #(s.name or '')*7 + (s.num or 0))
  p.look = {style=STYLE_LAYER[st], fade=FADE[st], beard=code:sub(2, 2) == 'b', bald=(st == 'q')}
  if st == 'k' then p.hair = {p.skin[1]*.72, p.skin[2]*.7, p.skin[3]*.7} end
  p.hs = ({.93, .965, 1.0, 1.035, 1.075})[tonumber(code:sub(3, 3)) or 3] or 1
  p.ws = ({.93, 1.0, 1.08})[tonumber(code:sub(4, 4)) or 2] or 1
  p.subIn = true
  ev(m, 'sub', tm.id, s.name)
  return true
end

local function busy(p) return p.off or p.stun > 0 or p.slide > 0 or p.down > 0 or p.dive > 0 end
local function oppGoalX(tm) return HL*tm.dir end
local function ownGoalX(tm) return -HL*tm.dir end
local function inOwnBox(tm, x, y) return abs(y) < BOXW and (x - ownGoalX(tm))*tm.dir < BOXL and (x - ownGoalX(tm))*tm.dir > -2 end


-- línea de la defensa rival (segundo jugador de campo más retrasado), en coordenadas del equipo que ataca
local function defLine(tm)
  local a, b2 = -99, -99
  for _, o in ipairs(tm.opp.players) do
    if not o.gk then
      local x = o.x*tm.dir
      if x > a then a, b2 = x, a elseif x > b2 then b2 = x end
    end
  end
  return b2
end

-- línea de fuera de juego para los atacantes de tm: el penúltimo rival (portero incluido), el balón o el medio campo
local function offLine(m, tm)
  local a, b2 = -99, -99
  for _, o in ipairs(tm.opp.players) do
    if not o.off then
      local x = o.x*tm.dir
      if x > a then a, b2 = x, a elseif x > b2 then b2 = x end
    end
  end
  return max(b2, m.ball.x*tm.dir, 0)
end

local function homePos(m, p, kickoffPose)
  local tm = p.team
  local f = p.f
  local st = tm.style
  local b = m.ball
  local depth = -HL + 4 + f[1]*2*HL*.84
  local xx, yy
  if kickoffPose then
    xx = min(-1.2, depth*.9)
    if p.idx >= 10 and m.kickTeam == tm then xx = p.idx == 11 and -.6 or -1.6 end
    if m.kickTeam ~= tm and xx > -9.8 and abs(f[2]) < .5 then xx = -9.8 end
    yy = f[2]*HW*.75
    if p.idx >= 10 and m.kickTeam == tm then yy = p.idx == 11 and .1 or -6 end
    return xx*tm.dir, clamp(yy, -HW + 1.5, HW - 1.5)
  end
  local bx = b.x*tm.dir
  local att = m.poss == tm
  local role = p.role
  local side = sgn(f[2])
  xx = depth + bx*.52 + (att and 7 or -4) + st.push
  yy = f[2]*HW*.8 + b.y*.28
  if role == 'cb' then
    -- centrales: siempre por detrás del balón, juntos, sin pasar mucho del centro del campo
    xx = min(xx, bx - (att and 13 or 5), 6 + st.push)
    yy = f[2]*HW*.5 + b.y*.35
    if att and bx < -8 then
      -- salida de balón: los centrales se abren para ofrecerse al que la tiene, sin quedarse detrás de él
      xx = min(max(xx, bx - 6), 6 + st.push)
      yy = f[2]*HW*.95 + b.y*.2
    end
  elseif role == 'fb' then
    local wb = tm.formName == '5-3-2'       -- carrileros: siempre largos
    local near = b.y*side > -4
    local o = b.owner
    if att and bx > -5 and (near or wb or st.high) then
      xx = min(bx + (near and 5 or -1), HL - 14); yy = side*(HW - 3)            -- el lateral del lado del balón dobla por fuera
    elseif att and bx > -5 then
      xx = min(xx, bx - 7); yy = side*HW*.5 + b.y*.3                            -- el del otro lado cierra por dentro por si se pierde
    elseif att and o ~= p and (near or wb or st.push >= 0) then
      -- el balón lo tienen atrás: los laterales suben y se pegan a la banda para dar salida
      xx = min(bx + (near and 13 or 9) + (wb and 3 or 0), 14 + st.push)
      yy = side*(HW - 2.5)
    else
      xx = min(xx, bx + (att and 2 or -4)); yy = side*HW*.62 + b.y*.3
    end
  elseif role == 'wing' then
    if att then
      xx = max(xx, bx + 7)
      if b.y*side < -6 and bx > HL - 30 then yy = side*7; xx = max(xx, HL - 13)     -- balón en la otra banda: llega al segundo palo
      else yy = side*(HW - 4.5) end                                                -- si no, bien abierto
    else
      xx = xx - 2; yy = side*HW*.6 + b.y*.3
    end
  elseif role == 'cm' then
    if att then
      if p.pivot and bx < -15 then xx = bx + 7; yy = b.y*.35 + f[2]*HW*.5         -- pivote en la salida: se ofrece en corto por delante de los centrales
      elseif p.pivot then xx = bx - 7; yy = b.y*.6 + f[2]*HW*.8                    -- pivote: apoyo por detrás
      elseif p.am then xx = bx + 10; yy = b.y*.4                                   -- mediapunta: entre líneas
      elseif bx > HL - 24 and abs(b.y) > 10 then xx, yy = HL - 19, b.y*.15         -- llega a la frontal para el pase atrás
      else
        -- interiores: se ofrecen por delante, escalonados (uno cerca, otro más arriba) y sin taparse entre ellos
        xx = bx + (p.idx % 2 == 0 and 6 or 12); yy = b.y*.5 + f[2]*HW*.8
        if bx < -8 then yy = b.y*.3 + f[2]*HW*1.1 end
      end
    else
      xx = bx - 9 + min(0, st.push)*.6 + (p.am and 6 or 0); yy = b.y*.55 + f[2]*HW*.45                                      -- cierran por dentro delante de la defensa
    end
  elseif role == 'st' then
    if att then
      xx = max(bx + 9, defLine(tm) - 1)                                           -- al hombro del último defensa
      yy = b.y*.3 + f[2]*HW*1.05 + sin((m.t or 0)*.8 + p.idx*2.3)*2.5
      if bx > HL - 24 and abs(b.y) > 10 then                                      -- balón en banda arriba: a rematar
        if p.idx == 10 then xx, yy = HL - 7, sgn(b.y)*3.5 else xx, yy = HL - 10.5, -sgn(b.y)*2.5 end
      end
    else
      xx = clamp(bx + 15, -8, 18 + st.push); yy = b.y*.4 + f[2]*HW*1.2         -- esperan la contra
    end
  end
  xx = clamp(xx, -HL + 3, HL - (role == 'st' and 6 or 10))
  if att and m.rules.offside and not p.gk then xx = min(xx, offLine(m, tm) - .7) end      -- no se queda en fuera de juego
  xx, yy = xx*tm.dir, clamp(yy, -HW + 1.5, HW - 1.5)
  -- sin balón, defensas y medios marcan al rival más cercano a su zona, por el lado de la portería
  if not att and (role == 'cb' or role == 'fb' or role == 'cm') and bx < 10 then
    local best, bd
    for _, o in ipairs(tm.opp.players) do
      if not o.gk and o ~= b.owner then
        local d = len(o.x - xx, o.y - yy)
        if d < 13 and (not bd or d < bd) then best, bd = o, d end
      end
    end
    if best then
      local gx = ownGoalX(tm)
      local dx, dy = norm(gx - best.x, -best.y)
      local w = role == 'cm' and .45 or .7
      xx, yy = xx*(1 - w) + (best.x + dx*1.8)*w, yy*(1 - w) + (best.y + dy*1.8)*w
    end
  end
  -- los atacantes se desmarcan: se apartan del defensa que tengan encima
  if att and (role == 'st' or role == 'wing') then
    for _, o in ipairs(tm.opp.players) do
      local dx, dy, d = norm(xx - o.x, yy - o.y)
      if d < 3 then yy = yy + (dy >= 0 and 1 or -1)*(3 - d) end
    end
    yy = clamp(yy, -HW + 1.5, HW - 1.5)
  end
  return xx, yy
end
M.homePos = homePos

local function moveTo(p, tx, ty, frac, stopR)
  local dx, dy, d = norm(tx - p.x, ty - p.y)
  if d < (stopR or .4) then p.tvx, p.tvy = 0, 0 return d end
  local s = min(p.speed*(frac or 1), d*3)
  p.tvx, p.tvy = dx*s, dy*s
  return d
end

local function faceTo(p, x, y)
  local dx, dy, d = norm(x - p.x, y - p.y)
  if d > .05 then p.fx, p.fy = dx, dy end
end

local function clearPass(m) for _, tm in ipairs(m.teams) do tm.passTo = nil end end

local function kick(m, p, vx, vy, vz, human)
  local b = m.ball
  if b.owner and b.owner ~= p then b.owner.kcd = .25 end
  b.thrown = m.phase == 'restart' and m.rs and m.rs.kind == 'throw' or nil
  b.owner, b.hold = nil, false
  b.vx, b.vy, b.vz = vx, vy, vz or 0
  b.curl = 0
  b.chip, b.fk, b.setPlay = nil, nil, nil
  -- quién está en fuera de juego en el momento del pase (no cuenta en saques de banda, de puerta ni córners)
  b.offs = nil
  local rk = m.phase == 'restart' and m.rs and m.rs.kind
  if m.rules.offside and not m.shoot and rk ~= 'throw' and rk ~= 'goalkick' and rk ~= 'corner' and not (m.rs and m.rs.set) then
    local line = offLine(m, p.team) + .35
    for _, q in ipairs(p.team.players) do
      if q ~= p and not q.off and q.x*p.team.dir > line then b.offs = b.offs or {}; b.offs[q] = true end
    end
  end
  if (vz or 0) > 0 then b.z = max(b.z, .05) end
  p.kcd = .28
  p.kickA = .34          -- solo para el dibujo: golpe y final del gesto
  b.kickT = m.t
  b.lastTeam, b.lastP = p.team, p
  clearPass(m)
  b.after = human and {p=p, t=.55, dx=norm(vx, vy)} or nil
  if b.after then local dx, dy = norm(vx, vy) b.after.dx, b.after.dy = dx, dy; b.after.sx, b.after.sy = p.team.stickX or 0, p.team.stickY or 0 end
  if m.phase == 'restart' then m.phase = 'play'; m.rs = nil end
  ev(m, 'kick', len(vx, vy) + abs(vz or 0))
end

local function minOppDist(tm, x, y)
  local best = 99
  for _, o in ipairs(tm.opp.players) do local d = len(o.x - x, o.y - y) if d < best then best = d end end
  return best
end

local function laneBlocked(tm, x0, y0, x1, y1)
  local dx, dy, d = norm(x1 - x0, y1 - y0)
  local pen = 0
  for _, o in ipairs(tm.opp.players) do
    local ox, oy = o.x - x0, o.y - y0
    local t = ox*dx + oy*dy
    if t > .8 and t < d - .5 then
      local perp = abs(ox*dy - oy*dx)
      if perp < 1.3 + t*.07 then pen = pen + 1 end
    end
  end
  return pen
end

-- pase raso o bombeado a un compañero, adelantando el balón a su carrera
local function passTo(m, p, q, lob, human, err)
  local tm = p.team
  local d0 = len(q.x - p.x, q.y - p.y)
  local lead = clamp(d0/22, .15, .9)
  local tx, ty = q.x + q.vx*lead, q.y + q.vy*lead
  if not human and q.role == 'st' and (q.x - p.x)*tm.dir > 6 then tx = tx + tm.dir*min(5, d0*.2) end   -- pase al hueco
  if q.run and q.run.kind == 'behind' then tx, ty = tx + (q.run.x - tx)*.3, ty + (q.run.y - ty)*.3 end   -- al espacio
  tx, ty = clamp(tx, -HL + .5, HL - .5), clamp(ty, -HW + .5, HW - .5)
  local dx, dy, d = norm(tx - p.x, ty - p.y)
  local pa = p.at and p.at.pa or 3
  local e = (rnd() - .5)*((err or 0)*.06*(1 - (pa - 3)*.15) + max(0, 3.4 - pa)*.035)
  if weakSide(p, dx, dy) then e = e*1.3 + (rnd() - .5)*.03 end
  dx, dy = dx*cos(e) - dy*sin(e), dx*sin(e) + dy*cos(e)
  if lob then
    local T = clamp(.75 + d*.02, .9, 1.7)
    local vh = d/T*1.02
    kick(m, p, dx*vh, dy*vh, .5*GRAV*T, human)
  else
    local v = clamp(9 + d*.62, 12, 28)*(1 + (pa - 3)*.03)
    kick(m, p, dx*v, dy*v, 0, human)
  end
  tm.passTo, tm.passT = q, 0
  if tm.human then tm.ctrl = q end
  if not lob then p.passA, p.kickA = .24, .24 end
  if human and not p.gk and p.role ~= 'cb' then
    -- pared: el que da el pase arranca hacia delante para la devolución
    local rx = clamp(p.x*tm.dir + 13, -HL + 10, HL - 8)*tm.dir
    local ry = clamp(p.y + (p.y > q.y and 3 or -3), -HW + 3, HW - 3)
    p.run = {kind='behind', x=rx, y=ry, t=2.4}; p.runCd = 0
  end
  ev(m, 'pass', tm.id)
end

local function bestPassAI(m, p, forwardOnly)
  local tm = p.team
  local best, bs
  for _, q in ipairs(tm.players) do
    if q ~= p and not q.gk and not q.off then
      local dx, dy, d = norm(q.x - p.x, q.y - p.y)
      if d > 6 and d < 40 then
        local gain = (q.x - p.x)*tm.dir
        local open = minOppDist(tm, q.x, q.y)
        local s = gain*.09 + min(open, 8)*.3 - laneBlocked(tm, p.x, p.y, q.x, q.y)*2.2 - d*.015
        local rq = q.role
        if gain > 3 and (rq == 'st' or rq == 'wing') then s = s + .9 end          -- mejor a los de arriba
        if q.run then s = s + (q.run.kind == 'behind' and gain > 4 and .8 or .5) end -- y al que se desmarca
        if gain < -6 and (rq == 'cb' or rq == 'fb') and p.x*tm.dir < -15 then s = s - 1 end
        if forwardOnly and gain < 4 then s = s - 5 end
        if not bs or s > bs then best, bs = q, s end
      end
    end
  end
  return best, bs or -99
end

-- busca al compañero mejor situado dentro de un cono en la dirección (dx, dy)
local function coneMate(p, dx, dy, cosMin, dmin, dmax)
  local best, bs
  for _, q in ipairs(p.team.players) do
    if q ~= p and not q.off then
      local qx, qy, d = norm(q.x - p.x, q.y - p.y)
      local c = qx*dx + qy*dy
      if c > cosMin and d > dmin and d < dmax then
        local s = c*2.2 - d/45 + min(minOppDist(p.team, q.x, q.y), 6)*.06 - laneBlocked(p.team, p.x, p.y, q.x, q.y)*.35
        if q.gk then s = s - 1.2 end
        if not bs or s > bs then best, bs = q, s end
      end
    end
  end
  return best
end

-- disparo a puerta; ay = -1..1 elige palo, power 0..1
-- falta directa: por encima de la barrera y a caer; con poca fuerza se queda corta, con mucha se va alta
local function fkShot(m, p, power, human, ay)
  -- La carga decide la altura con la que llega: con poca bota antes de la portería o se estrella en la barrera,
  -- hacia la mitad entra por debajo del larguero y con casi toda se va alta. El lado se elige con el joystick.
  local tm = p.team
  local gx = oppGoalX(tm)
  local ty = (ay and abs(ay) > .3) and sgn(ay)*(GOAL - .7) or (p.y > 0 and -1 or 1)*(GOAL - .9)
  local fa = 1 - ((p.at and p.at.sh or 3) - 3)*.17
  if human then ty = ty + (rnd() - .5)*.5*fa else ty = ty + (rnd() - .5)*tm.aimErr*2*fa end
  local dx, dy, d = norm(gx - p.x, ty - p.y)
  local T = d/(18 + 7*power)
  local zg = -1.0 + power*4.0 + (rnd() - .5)*.4
  local vz = (zg + .5*GRAV*T*T)/T
  -- rosca hacia dentro, compensada en la salida para que acabe donde se apunta
  local curl = sgn(ty - p.y + 1e-3)*tm.dir*.2
  local ang = -curl*(1 - math.exp(-1.2*T))/1.2*.55
  dx, dy = dx*cos(ang) - dy*sin(ang), dx*sin(ang) + dy*cos(ang)
  kick(m, p, dx*d/T*1.04, dy*d/T*1.04, vz, false)       -- sin efecto posterior: el joystick aquí solo apunta
  m.ball.curl = curl
  m.ball.fk = true
  m.ball.shotT = m.t
  ev(m, 'shot', tm.id, power)
end

local function shoot(m, p, dx, dy, power, human, ay)
  local tm = p.team
  local gx = oppGoalX(tm)
  local toGoal = len(gx - p.x, -p.y)
  if m.phase == 'restart' and m.rs and m.rs.kind == 'freekick' and toGoal < 33 and toGoal > 13 and dx*tm.dir > .3 then
    return fkShot(m, p, power, human, ay)
  end
  local sh = p.at and p.at.sh or 3
  local weak = weakSide(p, dx, dy)
  local acc = (1 - (sh - 3)*.17)*(weak and 1.3 or 1)          -- cuánto se le va el tiro
  local sp = (20 + 14*power)*(1 + (sh - 3)*.035)*(weak and .94 or 1)
  -- el humano elige: poca carga = colocado (raso, ajustado al palo, con rosca); mucha = fuerte (rápido pero menos preciso)
  local placed = human and power < M.PLACED
  local curl = 0
  if dx*tm.dir > .3 and toGoal < 36 then
    local ty
    if ay and abs(ay) > .3 then ty = sgn(ay)*(GOAL - (placed and M.AIM_IN[1] or M.AIM_IN[2]))
    elseif placed then ty = (p.y > 0 and -1 or 1)*(GOAL - .5)          -- sin apuntar: al palo largo
    else ty = clamp(-p.y*.12, -1.5, 1.5) + (rnd() - .5)*1.6 end
    if not human then ty = ty + (rnd() - .5)*tm.aimErr*((m.rs and m.rs.kind == 'penalty') and .7 or 1.6)*acc
    elseif not placed then ty = ty + (rnd() - .5)*(power - .3)*2.6*(toGoal/20)*acc
    else ty = ty + (rnd() - .5)*max(0, acc - .75)*1.5*(toGoal/20) end
    dx, dy = norm(gx - p.x, ty - p.y)
    if placed then
      -- rosca hacia dentro: sale abierto y se cierra al palo
      curl = sgn(ty - p.y + 1e-3)*tm.dir*.28
      -- la salida se abre lo justo para que la rosca lo devuelva al punto elegido (depende de lo que tarde en llegar)
      local kT = 1.2*toGoal/(19.5 + 10*power)*M.AIM_IN[3]
      local open = curl/1.2*(1 - (1 - math.exp(-kT))/kT)*M.AIM_IN[4]
      local c, sn = cos(-open), sin(-open)
      dx, dy = dx*c - dy*sn, dx*sn + dy*c
    end
  end
  local vz = 1.2 + 4.6*power*power
  if placed then sp = (19.5 + 10*power)*(1 + (sh - 3)*.03); vz = .5 + 1.6*power end
  if toGoal < 12 then vz = vz*.6 end
  kick(m, p, dx*sp, dy*sp, vz, human)
  m.ball.curl = curl
  m.ball.shotT = m.t
  ev(m, 'shot', tm.id, power)
end

-- vaselina: por encima del portero que ha salido, a caer en la portería
local function chip(m, p, human, ay)
  local tm = p.team
  local gx = oppGoalX(tm)
  local ty = (ay and abs(ay) > .3) and sgn(ay)*(GOAL - 1.4) or clamp(-p.y*.1, -1.2, 1.2)
  if not human then ty = ty + (rnd() - .5)*tm.aimErr*1.4 end
  local dx, dy, d = norm(gx + tm.dir*.6 - p.x, ty - p.y)
  local T = clamp(1.02 + d*.016, 1.15, 1.45)      -- pasa por encima del portero y cae bajo el larguero
  local e = human and (rnd() - .5)*.07 or (rnd() - .5)*.16
  kick(m, p, dx*d/T*(1 + e), dy*d/T*(1 + e), .5*GRAV*T, human)
  m.ball.chip = true
  m.ball.shotT = m.t
  ev(m, 'chip', tm.id)
  ev(m, 'shot', tm.id, .4)
end

-- ¿ha salido el portero rival? (lejos de su línea y cerca del que lleva el balón)
local function keeperOut(p)
  local tm = p.team
  local gx = oppGoalX(tm)
  local gk = tm.opp.players[1]
  return len(gx - p.x, p.y) < 32 and len(gk.x - gx, gk.y) > 3.2 and len(gk.x - p.x, gk.y - p.y) < 15
end

---------------------------------------------------------------- saques
local function nearestOutfield(tm, x, y)
  local best, bd
  for _, q in ipairs(tm.players) do
    if not q.gk and not q.off then local d = len(q.x - x, q.y - y) if not bd or d < bd then best, bd = q, d end end
  end
  return best
end

function M.kickoff(m, teamId, first)
  m.celeb = nil
  for _, q in ipairs(m.all or {}) do q.celebK = nil end
  local b = m.ball
  m.kickTeam = m.teams[teamId]
  m.poss = m.kickTeam
  b.x, b.y, b.z, b.vx, b.vy, b.vz, b.owner, b.hold, b.curl, b.after = 0, 0, 0, 0, 0, 0, nil, false, 0, nil
  for _, p in ipairs(m.all) do
    p.x, p.y = homePos(m, p, true)
    p.vx, p.vy, p.tvx, p.tvy, p.stun, p.slide, p.down, p.dive, p.kcd = 0, 0, 0, 0, 0, 0, 0, 0, 0
    p.fx, p.fy = p.team.dir, 0
  end
  local tk
  for j = 11, 2, -1 do if not tk and not m.kickTeam.players[j].off then tk = m.kickTeam.players[j] end end
  M.restart(m, 'kickoff', m.kickTeam, 0, 0, tk)
  for _, tm in ipairs(m.teams) do if tm.human then tm.ctrl = tm == m.kickTeam and tk or tm.players[10] end end
end

-- jugadas a balón parado: quién va a cada zona y qué opciones tiene el que saca
M.PLAY_LABEL = {near='Primer palo', far='Segundo palo', short='En corto', free='Libre', direct='Tiro directo', cross='Centro al área'}
local function setupSet(m, rs)
  local tm, kind = rs.team, rs.kind
  local gx = oppGoalX(tm)
  local toGoal = len(gx - rs.x, rs.y)
  if kind ~= 'corner' and not (kind == 'freekick' and toGoal < 48) then return end
  local side = rs.y < 0 and -1 or 1
  local pool = {}
  for _, q in ipairs(tm.players) do if not q.gk and not q.off and q ~= rs.taker then pool[#pool+1] = q end end
  if #pool < 4 then return end
  local function take(score)
    local best, bs, bi
    for i, q in ipairs(pool) do local sc = score(q); if not bs or sc > bs then best, bs, bi = q, sc, i end end
    table.remove(pool, bi)
    return best
  end
  local function upf(q) return ((q.role == 'st' or q.role == 'wing') and 3 or (q.role == 'cm' and 1 or 0)) - len(gx - q.x, q.y)*.05 end
  local set = {spots={}, sel=1}
  set.short = take(function(q) return -len(q.x - rs.x, q.y - rs.y) - ((q.role == 'st' or q.role == 'cb') and 6 or 0) end)
  set.near = take(upf)
  -- al segundo palo, el más alto de los que llegan a tiempo
  set.far = take(function(q) return (q.hs or 1)*30 - max(0, len(gx - q.x, q.y) - 30)*.6 + (q.role == 'st' and 1 or 0) end)
  set.pen = take(upf)
  local d = tm.dir
  if kind == 'corner' then
    set.plays = {'near', 'far', 'short', 'free'}
    set.spots[set.short] = {rs.x - d*2.5, rs.y - side*5}
  else
    set.plays = (rs.wall and toGoal < 33 and toGoal > 13) and {'direct', 'cross', 'short', 'free'} or {'cross', 'short', 'free'}
    local ux, uy = norm(-rs.x*.2, -rs.y - side*.01)
    set.spots[set.short] = {rs.x - d*2 + ux*2, rs.y + (abs(rs.y) > 8 and -side or side)*6.5}
  end
  set.spots[set.near] = {gx - d*10, side*2.5}
  set.spots[set.far] = {gx - d*11, -side*5.5}
  set.spots[set.pen] = {gx - d*13, -side*1}
  set.tgt = {near={gx - d*4.8, side*3.3}, far={gx - d*6, -side*4.3}, cross={gx - d*8.5, -side*2.2}}
  rs.set = set
end
-- ejecuta la jugada elegida
local function setDeliver(m, p, play, human)
  local rs = m.rs
  local set, tm = rs.set, p.team
  if play == 'short' then passTo(m, p, set.short, false, human, human and 0 or tm.aimErr) return end
  local q = play == 'near' and set.near or set.far
  local t = set.tgt[play]
  local wob = 1.1 + (3 - (p.at and p.at.pa or 3))*.45
  if not human then wob = wob*2.4 end
  local tx, ty = t[1] + (rnd() - .5)*wob, t[2] + (rnd() - .5)*wob*1.4
  local dx, dy, dd = norm(tx - p.x, ty - p.y)
  local T = play == 'near' and clamp(.72 + dd*.013, .85, 1.2) or clamp(.95 + dd*.02, 1.25, 1.7)
  kick(m, p, dx*dd/T, dy*dd/T, (1.75 + .5*GRAV*T*T)/T, false)        -- llega a la altura de la cabeza
  m.ball.setPlay = play
  tm.passTo, tm.passT = q, 0
  if tm.human then tm.ctrl = q end
  -- los otros rematadores también atacan su zona
  for _, o in ipairs{set.near, set.far, set.pen} do
    if o ~= q then
      local ot = o == set.near and set.tgt.near or (o == set.far and set.tgt.far or {t[1] - tm.dir*4, 0})
      o.run = {kind='behind', x=ot[1], y=ot[2], t=T + .6}; o.runCd = 0
    end
  end
  ev(m, 'pass', tm.id)
end

function M.restart(m, kind, tm, x, y, taker)
  local b = m.ball
  if m.shoot and kind ~= 'penalty' then m.shoot.res = m.shoot.res or 'miss' return end      -- tanda: el balón salió
  m.phase, m.phaseT = 'restart', 0
  b.x, b.y, b.z, b.vx, b.vy, b.vz, b.owner, b.hold, b.curl, b.after = x, y, 0, 0, 0, 0, nil, false, 0, nil
  if kind == 'penalty' and not taker then
    for _, j in ipairs{10, 11, 9, 8, 7, 6} do if not taker and not tm.players[j].off then taker = tm.players[j] end end
  end
  taker = taker or (kind == 'goalkick' and tm.players[1]) or nearestOutfield(tm, x, y)
  m.rs = {kind=kind, team=tm, x=x, y=y, taker=taker, t=0, ready=false}
  m.rs.far = min(2.5, max(0, len(taker.x - x, taker.y - y) - 10)/6)      -- si el lanzador está lejos, se le espera
  for _, t2 in ipairs(m.teams) do t2.charge, t2.bHold = nil, nil end       -- nada de pulsaciones a medias de antes del pitido
  if kind == 'freekick' then
    -- barrera: los rivales más cercanos se ponen a distancia entre el balón y la portería
    local gx = oppGoalX(tm)
    local ux, uy, d = norm(gx - x, -y*.85)
    if d < 31 and d > 12 then
      local list = {}
      for _, q in ipairs(tm.opp.players) do if not q.gk and not q.off then list[#list+1] = q end end
      table.sort(list, function(a, c) return len(a.x - x, a.y - y) < len(c.x - x, c.y - y) end)
      local n = d < 23 and 4 or 3
      m.rs.wall = {}
      for k = 1, min(n, #list) do
        local off = (k - (n + 1)/2)*.8
        m.rs.wall[list[k]] = {x + ux*8.2 - uy*off, y + uy*8.2 + ux*off}
      end
    end
  end
  setupSet(m, m.rs)
  m.poss = tm
  clearPass(m)
  if tm.human then tm.ctrl = taker end
  if kind ~= 'kickoff' then ev(m, 'whistle', kind) end
end

local function restartSpot(m)
  -- el lanzador se coloca detrás del balón, mirando hacia dentro del campo
  local rs = m.rs
  local tm = rs.team
  local ix, iy
  if rs.kind == 'throw' then ix, iy = 0, -sgn(rs.y)
  elseif rs.kind == 'corner' then ix, iy = norm(-rs.x*.15, -rs.y)
  elseif rs.kind == 'penalty' or (rs.kind == 'freekick' and rs.wall) then ix, iy = norm(oppGoalX(tm) - rs.x, -rs.y)
  else ix, iy = tm.dir, 0 end
  local off = rs.kind == 'throw' and .3 or .65
  return rs.x - ix*off, rs.y - iy*off, ix, iy
end

---------------------------------------------------------------- entrada humana
local intercept
-- pase al hueco: raso y adelantado al espacio; el compañero arranca a por él
local function throughTo(m, p, q, dx, dy, human)
  local tm = p.team
  local tx = q.x + q.vx*.5 + tm.dir*7 + dx*2.5
  local ty = q.y + q.vy*.5 + dy*2.5
  tx, ty = clamp(tx, -HL + 3, HL - 3), clamp(ty, -HW + 1.5, HW - 1.5)
  local ux, uy, d = norm(tx - p.x, ty - p.y)
  local v = clamp(10 + d*.66, 13, 27)
  kick(m, p, ux*v, uy*v, 0, human)
  tm.passTo, tm.passT = q, 0
  q.run = {kind='behind', x=tx, y=ty, t=2.6}
  p.passA, p.kickA = .24, .24
  if tm.human then tm.ctrl = q end
  ev(m, 'pass', tm.id)
end

-- quiebro: cambio brusco de dirección con el balón; protege el balón un instante y puede dejar clavado al rival de enfrente
local function feint(m, p, dx, dy)
  local tm = p.team
  p.dribCd = 1.1
  p.protect = max(p.protect or 0, .5)
  p.feintA = .28
  local dr = p.at and p.at.dr or 3
  p.feintK = dr >= 5 and 'spin' or (dr >= 4 and 'step' or nil)        -- ruleta, bicicleta o recorte seco
  local s = p.speed*1.06
  p.vx, p.vy = dx*s, dy*s
  p.sta = max(0, (p.sta or 1) - .07)
  for _, o in ipairs(tm.opp.players) do
    if not o.gk and not busy(o) and len(o.x - p.x, o.y - p.y) < 2.6 and rnd() < .5 + p.pace*.06 then o.stun = max(o.stun, .32) end
  end
  ev(m, 'feint', tm.id)
end
M.feint = feint
-- a quién iría el pase del jugador humano: primero un cono estrecho hacia donde apunta, luego uno ancho
local function passMate(p, dx, dy, lob)
  -- cuánta ayuda: con poca solo vale el compañero al que apuntas de verdad; con mucha, casi cualquiera de ese lado
  local as = p.team.assist or 2
  local q = coneMate(p, dx, dy, as == 3 and .9 or .8, lob and 7 or 3, lob and 55 or 46)
  if q or as == 3 then return q end
  return coneMate(p, dx, dy, as == 1 and .1 or .35, lob and 7 or 3, lob and 55 or 40)
end

local function humanControl(m, tm, inp, dt)
  local p = tm.ctrl
  tm.stickX, tm.stickY = inp.mx or 0, inp.my or 0
  if not p then return end
  if m.shoot and not (m.phase == 'restart' and m.rs and m.rs.taker == p) then p.tvx, p.tvy = 0, 0 return end
  local b = m.ball
  tm.aimMate = nil
  -- recepción asistida: el que recibe tu pase va solo al balón hasta controlarlo (o hasta que pulses un botón)
  if tm.passTo == p and not b.owner and not busy(p) and m.phase == 'play' and (tm.passT or 0) < (tm.assist == 1 and 2.6 or 1.8) and tm.assist ~= 3 and not inp.bP then
    local ix, iy = intercept(m, p)
    local d = len(ix - p.x, iy - p.y)
    local s = min(p.speed, d*3)
    if d > .2 then p.tvx, p.tvy = (ix - p.x)/d*s, (iy - p.y)/d*s else p.tvx, p.tvy = 0, 0 end
    local fx, fy, fd = norm(b.x - p.x, b.y - p.y)
    if fd > .05 then p.fx, p.fy = fx, fy end
    if not inp.aP then return end
  end
  local mx, my = inp.mx or 0, inp.my or 0
  local il = len(mx, my)
  local hasBall = b.owner == p
  local taking = m.phase == 'restart' and m.rs and m.rs.taker == p and m.rs.ready

  if not busy(p) and not (hasBall and b.hold) then
    if il > .15 then
      local s = p.speed*min(1, il*1.15)*(hasBall and .9 or 1)
      p.tvx, p.tvy = mx/il*s, my/il*s
      p.fx, p.fy = mx/il, my/il
    else p.tvx, p.tvy = 0, 0 end
  elseif hasBall and b.hold then
    if not p.gk or taking then p.tvx, p.tvy = 0, 0 end
    if il > .15 and not p.gk then p.fx, p.fy = mx/il, my/il end -- el lanzador de un saque solo gira
  end

  -- balón parado con jugadas: B cambia de jugada, A la ejecuta (en «Tiro directo» y «Libre» se saca como siempre)
  if taking and m.rs.set and hasBall then
    local set = m.rs.set
    if inp.bP then set.sel = set.sel % #set.plays + 1; tm.bHold = nil; tm.charge = nil return end
    local play = set.plays[set.sel]
    if play ~= 'free' and play ~= 'direct' then
      tm.charge, tm.bHold = nil, nil
      if inp.aP then setDeliver(m, p, play == 'cross' and 'far' or play, true) end
      return
    end
    inp = {mx=inp.mx, my=inp.my, a=inp.a, aP=inp.aP}                 -- B ya está usado
  end

  -- protección: parado con el balón y un rival encima, le da la espalda y lo aguanta un par de segundos
  local shielding = false
  if hasBall and not b.hold and il <= .15 and not busy(p) and m.phase == 'play' and (p.shieldT or 0) < 2.4 then
    local o, od
    for _, q in ipairs(tm.opp.players) do
      local d = len(q.x - p.x, q.y - p.y)
      if not q.off and (not od or d < od) then o, od = q, d end
    end
    if o and od < 2.6 then
      shielding = true
      p.shieldT = (p.shieldT or 0) + dt
      p.shield = .15
      p.protect = max(p.protect or 0, .1)
      p.fx, p.fy = norm(p.x - o.x, p.y - o.y)
    end
  end
  if not shielding then p.shieldT = max(0, (p.shieldT or 0) - dt*.7) end

  local dx, dy = p.fx, p.fy
  if il > .15 then dx, dy = mx/il, my/il end
  if hasBall and not b.hold then tm.aimMate = passMate(p, dx, dy) end
  -- quiebro al cambiar de golpe de dirección conduciendo
  p.dribCd = max(0, (p.dribCd or 0) - dt)
  if hasBall and not b.hold and il > .6 and not busy(p) then
    local sp = len(p.vx, p.vy)
    if sp > p.speed*.45 and p.dribCd <= 0 and (p.vx*dx + p.vy*dy)/sp < .3 then feint(m, p, dx, dy) end
  end

  -- acción A: toque corto = pase, mantener = disparo con potencia
  if hasBall or taking then
    if inp.aP then tm.charge = 0 end
    if tm.charge then
      if inp.a then tm.charge = tm.charge + dt end
      if not inp.a or tm.charge > .72 then
        local held = tm.charge
        tm.charge = nil
        if held < .26 then
          local q = passMate(p, dx, dy)
          if q then passTo(m, p, q, false, true)
          else kick(m, p, dx*19, dy*19, 0, true) end
        else
          shoot(m, p, dx, dy, clamp((held - .26)/.46, 0, 1), true, my)
        end
        return
      end
    end
    if inp.bP then tm.charge = nil; tm.bHold = 0 end
    if tm.bHold then
      if inp.b then tm.bHold = tm.bHold + dt end
      if tm.bHold >= .2 then
        -- mantener: centro o pase bombeado
        tm.bHold = nil
        if not taking and dx*tm.dir > .35 and keeperOut(p) then chip(m, p, true, my) return end
        local q = passMate(p, dx, dy, true)
        if q then passTo(m, p, q, true, true)
        else
          local T = 1.3
          kick(m, p, dx*20, dy*20, .5*GRAV*T, true)
        end
        return
      elseif not inp.b then
        -- toque: pase al hueco
        tm.bHold = nil
        local q = passMate(p, dx, dy)
        if q and not q.gk and not taking then throughTo(m, p, q, dx, dy, true)
        elseif q then passTo(m, p, q, false, true)
        else kick(m, p, dx*21, dy*21, 0, true) end
        return
      end
    end
  elseif m.phase == 'restart' and m.rs and m.rs.team == tm and m.rs.taker == p then
    tm.charge = nil
  else
    tm.charge = nil; tm.bHold = nil
    if inp.aP then
      local bd = len(b.x - p.x, b.y - p.y)
      if not b.owner and bd < 1.6 and b.z < 1.8 and p.kcd <= 0 and m.phase == 'play' then
        -- remate de primeras
        local gx = oppGoalX(tm)
        if dx*tm.dir > .2 and len(gx - p.x, p.y) < 30 then
          if b.z > .4 then p.volleyA = .4 end                 -- volea
          shoot(m, p, dx, dy, b.z > .4 and .85 or .75, true, my)
        else
          local q = coneMate(p, dx, dy, .8, 3, 40)
          if q then passTo(m, p, q, false, true) else kick(m, p, dx*20, dy*20, 1.5, true) end
        end
      else
        M.switchPlayer(m, tm, true, il > .3 and dx or nil, dy)
      end
    end
    local o = b.owner
    if inp.bP and not busy(p) and m.phase == 'play' and o and o.team ~= tm and not b.hold and len(b.x - p.x, b.y - p.y) < 2.3 then
      -- entrada de pie: mete la pierna sin tirarse; si falla, se queda un instante clavado
      local ux, uy = norm(b.x - p.x, b.y - p.y)
      p.fx, p.fy = ux, uy
      p.vx, p.vy = p.vx + ux*3.5, p.vy + uy*3.5
      p.pokeA, p.kcd = .28, .3
      local front = -(ux*o.fx + uy*o.fy)
      local pr = .33 + front*.12 + (tm.assist == 1 and .1 or (tm.assist == 3 and -.07 or 0)) + ((p.at and p.at.ta or 3) - (o.at and o.at.dr or 3))*.045
      if (o.protect or 0) > 0 then pr = pr*.35 end
      if rnd() < pr then
        o.stun = .4
        b.owner = nil
        b.vx, b.vy = p.vx*.5 + ux*2.5 + (rnd() - .5)*2, p.vy*.5 + uy*2.5 + (rnd() - .5)*2
        b.lastTeam, b.lastP = tm, p
        p.kcd = .05
        clearPass(m)
        ev(m, 'tackle', tm.id)
      else
        p.stun = .36
        ev(m, 'poke', tm.id)
      end
    elseif inp.bP and not busy(p) and m.phase == 'play' then
      p.slide = m.rain and .52 or .42; p.slideHit = nil
      p.vx, p.vy = dx*12, dy*12
      p.fx, p.fy = dx, dy
      ev(m, 'slide', tm.id)
    end
  end
end

function M.switchPlayer(m, tm, forced, dx, dy)
  local b = m.ball
  local best, bd
  if dx and tm.ctrl then
    -- con dirección: el compañero que está hacia donde apuntas (mejor cuanto más cerca del balón)
    local c0 = tm.ctrl
    local bs
    for _, q in ipairs(tm.players) do
      if not q.gk and q ~= c0 and not q.off then
        local qx, qy, d = norm(q.x - c0.x, q.y - c0.y)
        local c = qx*dx + qy*dy
        if c > .35 and d < 45 then
          local sc = (1 - c)*30 + d*.25 + len(q.x - b.x, q.y - b.y)*.45
          if not bs or sc < bs then best, bs = q, sc end
        end
      end
    end
    if best then tm.ctrl = best; tm.switchCd = .45 return end
  end
  for _, q in ipairs(tm.players) do
    if not q.gk and not q.off then
      local d = len(q.x - b.x - b.vx*.25, q.y - b.y - b.vy*.25)
      if q.stun > 0 or q.down > 0 then d = d + 4 end
      if not bd or d < bd then best, bd = q, d end
    end
  end
  if not best or best == tm.ctrl then return end
  local cd = tm.ctrl and len(tm.ctrl.x - b.x, tm.ctrl.y - b.y) or 99
  if forced or cd - bd > 5 or cd > 22 then
    tm.ctrl = best; tm.switchCd = .45
  end
end

---------------------------------------------------------------- IA
local function predictBall(m)
  local b = m.ball
  local tr = m.traj
  local x, y, z, vx, vy, vz = b.x, b.y, b.z, b.vx, b.vy, b.vz
  local n = 0
  for i = 1, 25 do
    for _ = 1, 2 do
      local dt = .05
      if z > 0 or vz > 0 then
        vz = vz - GRAV*dt; x, y, z = x + vx*dt, y + vy*dt, z + vz*dt
        if z < 0 then z = 0; if vz < -2 then vz = -vz*.45; vx, vy = vx*.85, vy*.85 else vz = 0 end end
      else
        local sp = len(vx, vy)
        if sp > 0 then local ns = max(0, sp - (2.4 + .2*sp)*dt); vx, vy = vx*ns/sp, vy*ns/sp end
        x, y = x + vx*dt, y + vy*dt
      end
    end
    n = n + 1
    local t = tr[n] or {}
    t.x, t.y, t.z, t.t = x, y, z, i*.1
    tr[n] = t
  end
  m.trajN = n
end

function intercept(m, p)
  local b = m.ball
  if b.owner then return b.x, b.y, len(b.x - p.x, b.y - p.y)/p.speed end
  local d0 = len(b.x - p.x, b.y - p.y)
  if d0 < 1 and b.z < 1.5 then return b.x, b.y, 0 end
  for i = 1, m.trajN do
    local t = m.traj[i]
    if t.z < 2 and len(t.x - p.x, t.y - p.y) <= p.speed*t.t + .6 then return t.x, t.y, t.t end
  end
  local t = m.traj[m.trajN]
  return t.x, t.y, 2.5 + len(t.x - p.x, t.y - p.y)/p.speed
end

local function carrierAI(m, p, dt)
  local tm = p.team
  local b = m.ball
  local gx = oppGoalX(tm)
  local toGoal = len(gx - p.x, p.y)
  p.decide = p.decide - dt
  if b.hold then
    -- saques y balón en manos del portero
    p.tvx, p.tvy = 0, 0
    if p.decide > 0 then return end
    local q, s = bestPassAI(m, p, false)
    local kind = m.rs and m.rs.kind
    if kind == 'penalty' then
      local dx, dy = norm(gx - p.x, -p.y)
      shoot(m, p, dx, dy, .5 + rnd()*.35, false, rnd() < .5 and 1 or -1)
    elseif kind == 'freekick' and m.rs.wall and (toGoal < 27 or rnd() < .5) then
      fkShot(m, p, .45 + rnd()*.3, false, rnd() < .5 and 1 or -1)
    elseif m.rs and m.rs.set and ((kind == 'corner' and rnd() < .5) or (kind ~= 'corner' and toGoal < 40 and rnd() < .3)) then
      local r = rnd()
      setDeliver(m, p, r < .18 and 'short' or (r < .55 and 'near' or 'far'), false)
    elseif kind == 'corner' then
      local tx, ty = gx - tm.dir*(8 + rnd()*5), (rnd() - .5)*10
      local dx, dy, d = norm(tx - p.x, ty - p.y)
      local T = .9 + d*.02
      kick(m, p, dx*d/T, dy*d/T, .5*GRAV*T)
    elseif q then passTo(m, p, q, (kind == 'goalkick' or p.gk) and len(q.x - p.x, q.y - p.y) > 24, false, tm.aimErr)
    else
      local T = 1.5
      kick(m, p, tm.dir*22, (rnd() - .5)*8, .5*GRAV*T)
    end
    return
  end
  local nearOpp, nod = nil, 99
  for _, o in ipairs(tm.opp.players) do
    local d = len(o.x - p.x, o.y - p.y)
    if d < nod then nearOpp, nod = o, d end
  end
  if p.decide <= 0 then
    p.decide = tm.react + rnd()*.12
    local role = p.role
    local inFront = nearOpp and ((nearOpp.x - p.x)*tm.dir > -.5)
    local ax = (p.x - gx)*-tm.dir                 -- metros hasta la línea de fondo rival
    local own = (p.x*tm.dir + HL)                 -- metros desde la línea de fondo propia
    local function give(q, lobFar)
      local d = len(q.x - p.x, q.y - p.y)
      passTo(m, p, q, d > (lobFar or 27) and rnd() < .7, false, tm.aimErr)
    end
    local function longBall()
      local T = 1.5
      kick(m, p, tm.dir*21, (p.y > 0 and -1 or 1)*rnd()*9, .5*GRAV*T)
    end
    -- el portero sale: definir antes de que llegue
    local gk = tm.opp.players[1]
    if toGoal < 25 and len(gk.x - p.x, gk.y - p.y) < 8.5 and len(gk.x - gx, gk.y) > 3.5 and rnd() < .7 then
      local dx, dy = norm(gx - p.x, -p.y)
      if len(gk.x - p.x, gk.y - p.y) > 4.5 and rnd() < .15 then chip(m, p, false)
      else shoot(m, p, dx, dy, .5 + rnd()*.3, false, (gk.y - p.y) > 0 and -1 or 1) end
      return
    end
    -- disparo: los delanteros tiran antes y más a menudo
    local range = role == 'st' and 21 or (role == 'cb' and 13 or 18)
    local will = role == 'st' and .10 or (role == 'wing' and .07 or .04)
    if toGoal < range and (abs(p.y) < 17 or toGoal < 14) then
      local free = laneBlocked(tm, p.x, p.y, gx, 0) <= 1
      if rnd() < will + (range - toGoal)/range*.3 + (free and .08 or -.2) then
        local dx, dy = norm(gx - p.x, -p.y)
        shoot(m, p, dx, dy, .55 + rnd()*.45, false, rnd() < .5 and -1 or 1)
        return
      end
    end
    -- centro desde la banda
    if ax < 15 and abs(p.y) > 13 then
      local tx, ty = gx - tm.dir*(7 + rnd()*6), (rnd() - .5)*12
      local dx, dy, d = norm(tx - p.x, ty - p.y)
      local T = .85 + d*.018
      kick(m, p, dx*d/T, dy*d/T, .5*GRAV*T)
      return
    end
    local pressed = nod < 3.4 and inFront
    if own > 28 then
      -- pase al compañero que tira el desmarque
      local q, s = bestPassAI(m, p, true)
      if q and q.run and q.run.kind == 'behind' and s > 1.0 and rnd() < .45 then give(q, 30) return end
    end
    if role == 'cb' or role == 'fb' then
      -- defensas: nada de regates atrás; pase fácil o balón largo
      local q, s = bestPassAI(m, p, not pressed)
      if pressed or own < 30 then
        if nod < 5 or rnd() < .5 then
          if q and s > -.3 then give(q) return end
          q, s = bestPassAI(m, p, false)
          if q and s > -.3 then give(q) return end
          if nod < 4 then longBall() return end
        end
      elseif q and s > .8 and rnd() < .4 then give(q) return end
    elseif role == 'cm' then
      -- medios: distribuyen; buscan a los de arriba
      local q, s = bestPassAI(m, p, not pressed)
      if q and (pressed and s > -.5 or (s > 1.0 and rnd() < .45)) then give(q, 30) return end
      if pressed then q, s = bestPassAI(m, p, false); if q and s > -.5 then give(q) return end end
    elseif role == 'wing' then
      -- extremos: encaran por fuera; sueltan si se ven encerrados
      if pressed and (p.dribCd or 0) <= 0 and rnd() < .3 then
        local sd = (nearOpp.y - p.y) > 0 and -1 or 1
        local qx, qy = norm(tm.dir*.6, sd)
        feint(m, p, qx, qy); p.aimx, p.aimy = qx, qy
        p.decide = .35
        return
      end
      if pressed and rnd() < .55 then
        local q, s = bestPassAI(m, p, false)
        if q and s > -.2 then give(q) return end
      end
    else
      -- delanteros: si no hay tiro, descargan cuando los tapan
      if pressed and toGoal > 16 then
        local q, s = bestPassAI(m, p, false)
        if q and s > -.6 then give(q) return end
      end
    end
    -- conducción: hacia la portería (los extremos por la banda), esquivando rivales
    local tgy = (-p.y)*.6
    if role == 'wing' and ax > 16 then tgy = (sgn(p.f[2])*(HW - 5) - p.y)*1.2 end
    if (role == 'cb' or role == 'fb') and own < 35 then tgy = tgy*.2 end
    local ax2, ay2 = norm(gx - p.x, tgy)
    local sx, sy = 0, 0
    for _, o in ipairs(tm.opp.players) do
      local ox, oy = o.x - p.x, o.y - p.y
      local d = len(ox, oy)
      if d < 7 and (ox*ax2 + oy*ay2) > -1 then
        local qx, qy = -ay2, ax2
        local w = (7 - d)/7*1.8
        local s = (ox*qx + oy*qy) > 0 and -1 or 1
        sx, sy = sx + s*qx*w, sy + s*qy*w
      end
    end
    ax2, ay2 = ax2 + sx, ay2 + sy
    if abs(p.y) > HW - 4 then ay2 = ay2 - sgn(p.y)*.6 end
    p.aimx, p.aimy = norm(ax2, ay2)
  end
  local s = p.speed*.9
  p.tvx, p.tvy = p.aimx*s, p.aimy*s
  p.fx, p.fy = p.aimx, p.aimy
end

-- dónde y cuándo cruza el balón una línea x, contando la rosca (el portero la lee; antes creía que el tiro con efecto iba fuera)
local function crossAt(m, xLine)
  local b = m.ball
  local x, y, z, vx, vy, vz, c = b.x, b.y, b.z, b.vx, b.vy, b.vz, b.curl or 0
  local dir = sgn(vx)
  local h = .02
  for i = 1, 70 do
    if c ~= 0 then
      local cs, sn = cos(c*h), sin(c*h)
      vx, vy = vx*cs - vy*sn, vx*sn + vy*cs
      c = c*(1 - h*1.2)
    end
    if z > 0 or vz > 0 then
      vz = vz - GRAV*h
      vx, vy = vx*(1 - .12*h), vy*(1 - .12*h)
      z = z + vz*h
      if z <= 0 then z = 0; vz = vz < -2.2 and -vz*.45 or 0 end
    else
      local sp = len(vx, vy)
      if sp > 0 then local ns = max(0, sp - (m.rain and (1.5 + .15*sp) or (2.4 + .2*sp))*h); vx, vy = vx*ns/sp, vy*ns/sp end
    end
    x, y = x + vx*h, y + vy*h
    if (x - xLine)*dir >= 0 then return i*h, y, z end
  end
end

local function keeperAI(m, p, dt)
  local tm = p.team
  local b = m.ball
  local gx = ownGoalX(tm)
  if b.owner == p then
    p.holdT = p.holdT + dt
    p.tvx, p.tvy = 0, 0
    if p.holdT > .55 and p.down <= 0 and p.dive <= 0 then p.decide = 0; carrierAI(m, p, dt) end
    return
  end
  if p.dive > 0 then return end
  -- ¿viene un disparo?
  local toward = -b.vx*tm.dir
  if not b.owner and toward > 7 and m.t - (b.kickT or 0) < tm.gkReact then
    p.tvx, p.tvy = 0, 0
    return
  end
  if not b.owner and toward > 7 then
    -- si ha salido de la portería, ataja a su altura (achicando el ángulo) en vez de volver hacia la línea
    local lineX = gx + tm.dir*.9
    local out = (p.x - gx)*tm.dir > 2 and (b.x - p.x)*tm.dir > 1
    if out then lineX = p.x end
    local t, py = crossAt(m, lineX)
    local _, gy = crossAt(m, gx)
    if t and t < 1.3 then
      if abs(gy or py) < GOAL + 1.2 then
        local tx, ty = lineX, out and py or clamp(py, -GOAL - .3, GOAL + .3)
        local d = len(tx - p.x, ty - p.y)
        if d > .9 and t < .42 then
          -- estirada
          local dx, dy = norm(tx - p.x, ty - p.y)
          local reach = 2.7*tm.saveSkill
          local sp = min(d, reach)/.36
          p.dive, p.vx, p.vy = .55, dx*sp, dy*sp
          local zz = b.z + b.vz*.22
          p.diveKind = zz > 1.25 and 'high' or (zz < .4 and 'low' or nil)
          p.diveDir = sgn(dy)
          ev(m, 'dive', tm.id)
          return
        end
        moveTo(p, tx, ty, .55, .1)
        faceTo(p, b.x, b.y)
        return
      end
    end
  end
  -- salir a por un balón suelto en el área si llega antes que nadie
  if not b.owner and inOwnBox(tm, b.x, b.y) and abs(b.y) < BOXW - 3 then
    local _, _, myT = intercept(m, p)
    local oppBest = 99
    for _, o in ipairs(tm.opp.players) do local _, _, t = intercept(m, o) if t < oppBest then oppBest = t end end
    if myT < oppBest - .1 then
      local ix, iy = intercept(m, p)
      moveTo(p, ix, iy, 1.1, .1)
      faceTo(p, b.x, b.y)
      return
    end
  end
  -- mano a mano: si el delantero se planta solo, sale a taparle y se tira a sus pies
  if m.phase == 'restart' and m.rs and m.rs.kind == 'penalty' then
    moveTo(p, gx + tm.dir*.5, 0, .8, .1); faceTo(p, b.x, b.y)            -- en el penalti, sobre la línea
    return
  end
  local o = b.owner
  if o and o.team ~= tm and not b.hold then
    local od = len(o.x - gx, o.y)
    if od < 24 and abs(o.y) < 15 then
      local cover = 99
      for _, q in ipairs(tm.players) do
        if not q.gk and not busy(q) then
          local dq = len(q.x - o.x, q.y - o.y)
          if (q.x - o.x)*tm.dir < 1.5 and dq < cover then cover = dq end        -- defensas por detrás del balón
        end
      end
      if cover > 4.5 then
        local ux, uy = norm(o.x - gx, o.y)
        local r = min(od - 1.2, 12)
        moveTo(p, gx + ux*r, uy*r, 1, .1)
        faceTo(p, b.x, b.y)
        local bd = len(b.x - p.x, b.y - p.y)
        if bd < 1.7 and inOwnBox(tm, b.x, b.y) and (o.protect or 0) <= 0 and rnd() < 1.3*tm.saveSkill*dt then
          b.owner, b.hold, b.vx, b.vy, b.vz, b.z, b.after = p, true, 0, 0, 0, 0, nil
          p.holdT, p.decide = 0, .3
          b.lastTeam, b.lastP = tm, p
          m.poss = tm
          clearPass(m)
          o.stun = .4
          p.smotherA = .6
          ev(m, 'catch', tm.id)
          if tm.human then tm.ctrl = tm.players[10] end
        end
        return
      end
    end
  end
  -- colocación en la bisectriz entre balón y portería
  local dx, dy, d = norm(b.x - gx, b.y)
  local r = clamp(d*.13, .7, 4.5)
  local tx, ty = gx + dx*r, clamp(dy*r, -GOAL + .4, GOAL - .4)
  if b.owner and b.owner.team ~= tm and len(b.x - gx, b.y) < 13 then
    tx, ty = gx + dx*min(d - 2, 6), dy*min(d - 2, 6) -- achicar
  end
  moveTo(p, tx, ty, .9, .15)
  faceTo(p, b.x, b.y)
end

local function teamAI(m, tm, dt)
  local b = m.ball
  local owner = b.owner
  local hasBall = owner and owner.team == tm
  local rs = m.phase == 'restart' and m.rs

  -- quién va a por el balón
  local chaser, chaser2
  if not hasBall and not rs then
    local best, bt, best2, bt2
    local hctrl = tm.human and not m.demo and tm.ctrl
    for _, q in ipairs(tm.players) do
      if not q.gk and not busy(q) and q ~= hctrl then
        local _, _, t = intercept(m, q)
        if not bt or t < bt then best2, bt2 = best, bt; best, bt = q, t
        elseif not bt2 or t < bt2 then best2, bt2 = q, t end
      end
    end
    chaser = best
    if owner and (m.diff >= 2 or tm.human) and (tm.style.press >= 2 or (owner.x*tm.dir < -18)) then chaser2 = best2 end
    if hctrl then
      -- con un humano: un compañero ayuda a presionar y otro cubre
      chaser2 = owner and best or nil
      if owner then chaser = nil end
    end
  end

  -- desmarques: con el balón controlado, uno o dos compañeros rompen al espacio o se ofrecen en corto
  local hctrl0 = tm.human and not m.demo and tm.ctrl or nil
  tm.runT = (tm.runT or 0) - dt
  if hasBall and not rs and not b.hold and tm.runT <= 0 then
    -- si el balón lo lleva el jugador humano, los compañeros se desmarcan más y más a menudo
    local hum = hctrl0 and owner == hctrl0
    tm.runT = hum and (.16 + rnd()*.2) or (.3 + rnd()*.35)
    local active = 0
    for _, q in ipairs(tm.players) do if q.run then active = active + 1 end end
    if active < (hum and 3 or 2) then
      local cx = owner.x*tm.dir
      local dl = defLine(tm)
      local press = minOppDist(tm, owner.x, owner.y) < 4.5
      local best, bs, kind
      for _, q in ipairs(tm.players) do
        if q ~= owner and q ~= hctrl0 and not q.gk and not q.run and (q.runCd or 0) <= 0 and not busy(q) then
          local role = q.role
          local qx = q.x*tm.dir
          local d = len(q.x - owner.x, q.y - owner.y)
          local mid = hum and (role == 'cm' or (role == 'fb' and cx > -34)) and not q.pivot
          if (role == 'st' or role == 'wing' or q.inter or q.am or mid) and d < (hum and 42 or 36) and qx > cx - (hum and 9 or 5) and qx < HL - 11 then
            local sc = rnd() + (role == 'st' and .55 or (mid and .1 or .3)) - d*.012 + (cx > -12 and .3 or 0)
            if hum then
              -- prima a los que están hacia donde mira el que lleva el balón
              local ux, uy = norm(q.x - owner.x, q.y - owner.y)
              sc = sc + .3 + max(0, ux*owner.fx + uy*owner.fy)*.35
            end
            if not bs or sc > bs then best, bs, kind = q, sc, 'behind' end
          end
          if press and (role == 'cm' or role == 'st' or role == 'wing') and d > 9 and d < 26 then
            local sc = 1.5 + rnd()*.5 - d*.02
            if not bs or sc > bs then best, bs, kind = q, sc, 'short' end
          end
        end
      end
      if best and bs > tm.style.runs then
        local rx, ry
        if kind == 'behind' then
          local far = max(dl + 6, best.x*tm.dir + 11)
          if best.role == 'fb' or best.role == 'cm' then far = min(far, best.x*tm.dir + 17) end       -- los de atrás no cruzan medio campo de una carrera
          local tx = clamp(far, -HL + 10, HL - 7)*tm.dir
          local by2, bo
          for _, off in ipairs{-9, -4, 0, 4, 9} do
            local yy = clamp(best.y + off, -HW + 3, HW - 3)
            local o = minOppDist(tm, tx, yy) - abs(yy)*.08 - abs(off)*.05
            if not bo or o > bo then by2, bo = yy, o end
          end
          rx, ry = tx, by2
          best.run = {kind=kind, x=rx, y=ry, t=2.2 + rnd()*.9}; best.askA = .45
        else
          local dx, dy = norm(best.x - owner.x, best.y - owner.y)
          local bo
          for _, ang in ipairs{0, .6, -.6, 1.1, -1.1} do
            local ex, ey = dx*cos(ang) - dy*sin(ang), dx*sin(ang) + dy*cos(ang)
            local tx, ty = owner.x + ex*9, clamp(owner.y + ey*9, -HW + 2, HW - 2)
            local o = minOppDist(tm, tx, ty) - laneBlocked(tm, owner.x, owner.y, tx, ty)*4 - abs(ang)
            if not bo or o > bo then rx, ry, bo = tx, ty, o end
          end
          best.run = {kind=kind, x=rx, y=ry, t=1.5 + rnd()*.5}
        end
      end
    end
  end

  for _, p in ipairs(tm.players) do
    p.kcd = max(0, p.kcd - dt)
    if p.runCd then p.runCd = p.runCd - dt end
    if p.run then
      p.run.t = p.run.t - dt
      if p.run.t <= 0 or m.poss ~= tm or rs or owner == p or p == hctrl0 or tm.passTo == p then
        p.run = nil; p.runCd = hctrl0 and (.8 + rnd()*1.4) or (2 + rnd()*3)
      end
    end
    if m.shoot and not p.gk and not (rs and rs.taker == p) and m.phase == 'play' then
      p.tvx, p.tvy = 0, 0                                  -- tanda de penaltis: nadie más interviene
    elseif p == tm.ctrl and tm.human and not m.demo and not (rs and rs.taker == p and not rs.ready) then
      -- lo mueve el jugador humano
    elseif rs and rs.taker == p and rs.ready then
      if owner == p then carrierAI(m, p, dt) end
    elseif busy(p) or (p.rueT or 0) > 0 then
      p.tvx, p.tvy = 0, 0
    elseif p.gk then
      if rs and rs.taker == p then
        local sx, sy, ix, iy = restartSpot(m)
        local dd = moveTo(p, sx, sy, 1.1, .05)
        if dd > .9 then p.fx, p.fy = norm(sx - p.x, sy - p.y) else p.fx, p.fy = ix, iy end
      else keeperAI(m, p, dt) end
    elseif owner == p then
      carrierAI(m, p, dt)
    elseif rs and rs.taker == p then
      local sx, sy, ix, iy = restartSpot(m)
      -- va corriendo de cara hasta el balón y solo al llegar se gira hacia el campo (antes parecía que patinaba de lado)
      local dd = moveTo(p, sx, sy, 1.15, .05)
      if dd > .9 then p.fx, p.fy = norm(sx - p.x, sy - p.y) else p.fx, p.fy = ix, iy end
    elseif tm.passTo == p then
      local ix, iy = intercept(m, p)
      moveTo(p, ix, iy, 1, .2)
      faceTo(p, b.x, b.y)
    elseif p == chaser then
      local ix, iy = intercept(m, p)
      if owner then
        -- interponerse entre el poseedor y la portería propia
        local gx = ownGoalX(tm)
        local dx, dy = norm(gx - owner.x, -owner.y)
        ix, iy = owner.x + owner.vx*.15 + dx*.5, owner.y + owner.vy*.15 + dy*.5
      end
      moveTo(p, ix, iy, 1, .05)
      faceTo(p, b.x, b.y)
      if owner and tm.slideRate > 0 then
        local d = len(b.x - p.x, b.y - p.y)
        if d < 2.3 and d > 1 and rnd() < tm.slideRate*dt then
          local dx, dy = norm(b.x + owner.vx*.12 - p.x, b.y + owner.vy*.12 - p.y)
          p.slide, p.vx, p.vy, p.fx, p.fy = m.rain and .52 or .42, dx*12, dy*12, dx, dy; p.slideHit = nil
          ev(m, 'slide', tm.id)
        end
      end
    elseif p == chaser2 then
      -- segundo hombre: cubre por delante de la portería
      local gx = ownGoalX(tm)
      local tx, ty = (owner.x*.65 + gx*.35), owner.y*.6
      moveTo(p, tx, ty, .85, .5)
      faceTo(p, b.x, b.y)
    else
      local hx, hy = homePos(m, p, false)
      if rs then
        if rs.kind == 'kickoff' then hx, hy = homePos(m, p, true) end
        -- distancia reglamentaria al saque
        local far = rs.kind == 'freekick' and 8.5 or 7
        if rs.team ~= tm then
          local dx, dy, d = norm(hx - rs.x, hy - rs.y)
          if d < far then hx, hy = rs.x + dx*far, rs.y + dy*far end
        end
        if rs.wall and rs.wall[p] then hx, hy = rs.wall[p][1], rs.wall[p][2] end
        if rs.set and rs.set.spots[p] then hx, hy = rs.set.spots[p][1], rs.set.spots[p][2] end
        if rs.kind == 'penalty' then
          -- todos fuera del área menos el lanzador y el portero
          local ax = hx*rs.team.dir
          if m.shoot then hx, hy = (tm == rs.team and -3 or 3), (p.idx - 6)*1.7
          elseif ax > HL - BOXL - 1.5 then hx = (HL - BOXL - 2 - (p.idx % 3)*1.3)*rs.team.dir; if abs(hy) < 9 then hy = hy + sgn(hy + (p.idx % 2 - .5))*5 end end
        end
      end
      if p.run and not rs then
        -- desmarque: a tope hasta el hueco y allí pide el balón (sin adelantarse a la línea antes del pase)
        local rx = p.run.x
        if m.rules.offside and b.owner then
          -- casi siempre aguanta en línea; a veces arranca antes de tiempo y cae en fuera de juego
          if p.run.risk == nil then p.run.risk = p.run.kind == 'behind' and rnd() < .2 end
          local ol = offLine(m, tm)
          if p.run.risk then rx = min(max(rx*tm.dir, ol + 1.5), HL - 8)*tm.dir else rx = min(rx*tm.dir, ol - .6)*tm.dir end
        end
        if moveTo(p, rx, p.run.y, 1, .7) < 1 then p.run.t = min(p.run.t, .5); faceTo(p, b.x, b.y) end
      else
        -- acompaña la jugada: corre de verdad si su sitio se le escapa, trota si está cerca
        local d = len(hx - p.x, hy - p.y)
        moveTo(p, hx, hy, d > 6 and 1 or (d > 2.5 and .82 or .55), .8)
        if d < 1.5 then faceTo(p, b.x, b.y) end
      end
    end
  end
end

---------------------------------------------------------------- física
local function updatePlayers(m, dt)
  for _, p in ipairs(m.all) do
    if p.off then
      p.x, p.y, p.vx, p.vy, p.tvx, p.tvy, p.stun, p.run = 0, -HW - 30, 0, 0, 0, 0, 1, nil
      if p.team.ctrl == p then M.switchPlayer(m, p.team, true) end
    end
    p.stun = max(0, p.stun - dt)
    if p.protect then p.protect = p.protect - dt end
    if p.feintA then p.feintA = p.feintA - dt end
    if p.headA then p.headA = p.headA - dt end
    for _, k in ipairs(ANIMT) do if p[k] then p[k] = p[k] - dt; if p[k] <= 0 then p[k] = nil end end end
    -- hacia dónde mira: los que no lleva el jugador ni conducen el balón miran a donde corren; el que defiende
    -- cerca del balón y va despacio no le pierde la cara (retrocede o se desplaza de lado); el portero, siempre al balón
    if not busy(p) and m.ball.owner ~= p and not (p.team.human and not m.demo and p.team.ctrl == p) then
      local bl = m.ball
      local sp0 = len(p.vx, p.vy)
      local jockey = p.gk or (m.poss ~= p.team and sp0 < p.base*.6 and len(bl.x - p.x, bl.y - p.y) < 15)
      if jockey then
        local fx, fy, fd = norm(bl.x - p.x, bl.y - p.y)
        if fd > .3 then p.fx, p.fy = fx, fy end
      elseif sp0 > 1.4 then p.fx, p.fy = p.vx/sp0, p.vy/sp0 end
    end
    if p.dribCd and not p.team.human then p.dribCd = p.dribCd - dt end
    if p.kickA then p.kickA = p.kickA - dt end
    if p.passA then p.passA = p.passA - dt end
    if p.trapA then p.trapA = p.trapA - dt end
    if p.shield then p.shield = p.shield - dt end
    if p.pokeA then p.pokeA = p.pokeA - dt end
    if p.punchA then p.punchA = p.punchA - dt end
    if p.footA then p.footA = p.footA - dt end
    if p.rueT then p.rueT = p.rueT - dt end
    if p.slide > 0 then
      p.slide = p.slide - dt
      local k = 1 - dt*2.2
      p.vx, p.vy = p.vx*k, p.vy*k
      if p.slide <= 0 then p.down = .3; p.slideHit = nil end
    elseif p.dive > 0 then
      p.dive = p.dive - dt
      local k = 1 - dt*1.5
      p.vx, p.vy = p.vx*k, p.vy*k
      if p.dive <= 0 then p.down = (m.ball.owner == p) and .7 or .45 end      -- si la ha blocado, se queda un momento abrazado al balón
    elseif p.down > 0 then
      p.down = p.down - dt
      p.vx, p.vy = p.vx*(1 - dt*8), p.vy*(1 - dt*8)
    else
      local acc = p.acc*(.8 + .2*p.sta)*dt*(m.rain and .8 or .93)
      local ddx, ddy = p.tvx - p.vx, p.tvy - p.vy
      local dl = len(ddx, ddy)
      -- inercia: frenar o darse la vuelta a la carrera cuesta más que arrancar
      if ddx*p.vx + ddy*p.vy < 0 and p.vx*p.vx + p.vy*p.vy > 9 then acc = acc*.78 end
      if dl > acc then ddx, ddy = ddx/dl*acc, ddy/dl*acc end
      p.vx, p.vy = p.vx + ddx, p.vy + ddy
      -- el cuerpo se inclina hacia donde acelera de lado
      local lt = clamp(ddy/dt*.0055, -.17, .17)
      p.lean = (p.lean or 0) + (lt - (p.lean or 0))*min(1, dt*9)
      if p.stun > 0 then p.vx, p.vy = p.vx*.5, p.vy*.5 end
    end
    p.x, p.y = p.x + p.vx*dt, p.y + p.vy*dt
    p.x, p.y = clamp(p.x, -HL - 4, HL + 4), clamp(p.y, -HW - 3, HW + 3)
    local sp = len(p.vx, p.vy)
    -- fuelle: correr a tope lo gasta y baja la punta; trotando se recupera. Cansancio: lo corrido en el partido
    if not p.gk then
      local effort = sp/p.base
      if effort > .8 then p.sta = max(0, p.sta - dt*.05*(effort - .6)/.4)
      elseif effort < .45 then p.sta = min(1, p.sta + dt*.1)
      else p.sta = min(1, p.sta + dt*.035) end
      p.dist = p.dist + sp*dt
      p.tired = min(1, p.dist/(m.halfLen*2*5.5))
      p.speed = p.base*(.85 + .15*p.sta)*(1 - .05*p.tired)
    end
    p.anim = p.anim + (sp > .3 and (1.3 + .17*sp) or 0)*dt*(12/2.2)*(p.cad or 1)     -- cadencia: pasos más cortos al trote, no a cámara lenta
    if sp < .3 then p.anim = p.anim*.9 end
  end
  -- separación suave
  local all = m.all
  for i = 1, #all do
    local a = all[i]
    for j = i + 1, #all do
      local c = all[j]
      local dx, dy = c.x - a.x, c.y - a.y
      local d2 = dx*dx + dy*dy
      if d2 < .64 and d2 > 1e-6 then
        local d = sqrt(d2)
        local push = (.8 - d)*.5
        dx, dy = dx/d*push, dy/d*push
        a.x, a.y, c.x, c.y = a.x - dx, a.y - dy, c.x + dx, c.y + dy
      end
    end
  end
end

local function ballLoose(m, dt)
  local b = m.ball
  -- efecto (aftertouch)
  if b.curl ~= 0 then
    local c, s = cos(b.curl*dt), sin(b.curl*dt)
    b.vx, b.vy = b.vx*c - b.vy*s, b.vx*s + b.vy*c
    b.curl = b.curl*(1 - dt*1.2)
  end
  if b.z > 0 or b.vz > 0 then
    b.vz = b.vz - GRAV*dt
    local k = 1 - .12*dt
    b.vx, b.vy = b.vx*k, b.vy*k
    b.x, b.y, b.z = b.x + b.vx*dt, b.y + b.vy*dt, b.z + b.vz*dt
    if b.z <= 0 then
      b.z = 0
      if b.vz < -2.2 then b.vz = -b.vz*(m.rain and .3 or .45); b.vx, b.vy = b.vx*.85, b.vy*.85; ev(m, 'bounce') else b.vz = 0 end
    end
  else
    local sp = len(b.vx, b.vy)
    if sp > 0 then
      local ns = max(0, sp - (m.rain and (1.5 + .15*sp) or (2.4 + .2*sp))*dt)       -- mojado, el balón corre más
      b.vx, b.vy = b.vx*ns/sp, b.vy*ns/sp
    end
    b.x, b.y = b.x + b.vx*dt, b.y + b.vy*dt
  end
end

local function goalScored(m, tm)
  if m.shoot then
    if not m.shoot.res then m.shoot.res = 'goal'; ev(m, 'goal', tm.id); m.shake = .4 end
    return
  end
  m.score[tm.id] = m.score[tm.id] + 1
  m.phase, m.phaseT, m.scorer = 'goal', 0, tm
  m.goalsList = m.goalsList or {}
  local who = m.ball.lastP
  m.celeb = (who and who.team == tm and not who.gk) and {p=who, kind=m.forceCeleb or (floor(rnd()*3) + 1), side=who.y < 0 and -1 or 1} or nil
  m.goalsList[#m.goalsList+1] = {team=tm.id, min=M.minute(m), num=who and who.num, name=who and who.name, own=who and who.team ~= tm}
  m.shake = .6
  ev(m, 'goal', tm.id)
end

-- falta: el árbitro para el juego, enseña tarjeta si toca y se saca falta o penalti
local function foul(m, p, o, hard)
  local tm, vt = p.team, o.team
  local b = m.ball
  o.stun, o.down = 1.1, 1.0
  o.tumbleA = .45
  p.protestT = 2.2
  b.owner, b.hold, b.after, b.offs = nil, false, nil, nil
  b.vx, b.vy, b.vz = b.vx*.3, b.vy*.3, 0
  clearPass(m)
  m.foulN[tm.id] = m.foulN[tm.id] + 1
  local x, y = clamp(o.x, -HL + 1, HL - 1), clamp(o.y, -HW + 1, HW - 1)
  local pen = inOwnBox(tm, x, y)
  -- ¿ocasión manifiesta? el que recibe la falta se iba solo
  local gx = ownGoalX(tm)
  local last = len(o.x - gx, o.y) < 26 and abs(o.y) < 16
  if last then
    for _, q in ipairs(tm.players) do
      if q ~= p and not q.gk and not q.off and (q.x - o.x)*tm.dir < 2 and len(q.x - o.x, q.y - o.y) < 16 then last = false end
    end
  end
  local card
  local r = rnd()
  if last and r < .3 then card = 'red'
  elseif hard then card = r < .02 and 'red' or (r < .45 and 'yellow' or nil)
  elseif r < (m.foulN[tm.id] > 4 and .3 or .16) then card = 'yellow' end
  if card == 'yellow' then
    p.yellow = (p.yellow or 0) + 1
    if p.yellow >= 2 then card = 'red2' end
  end
  if card then m.cards[#m.cards+1] = {team=tm.id, num=p.num, name=p.name, card=card, min=M.minute(m)} end
  m.phase, m.phaseT = 'foul', 0
  m.pend = {kind=pen and 'penalty' or 'freekick', team=vt, x=x, y=y, card=card, by=p, on=o, why='foul'}
  ev(m, 'foul', tm.id, card)
end

local function offside(m, p)
  local b = m.ball
  b.owner, b.hold, b.after, b.offs = nil, false, nil, nil
  b.vx, b.vy, b.vz = 0, 0, 0
  clearPass(m)
  m.offN = m.offN or {0, 0}
  m.offN[p.team.id] = m.offN[p.team.id] + 1
  m.phase, m.phaseT = 'foul', 0
  m.pend = {kind='freekick', team=p.team.opp, x=clamp(p.x, -HL + 1, HL - 1), y=clamp(p.y, -HW + 1, HW - 1), on=p, why='offside'}
  ev(m, 'offside', p.team.id)
end

-- líneas de fondo, banda, postes y red
local function checkBounds(m, prevX, prevY)
  local b = m.ball
  if m.phase ~= 'play' then return end
  local side = sgn(b.x)
  if abs(b.x) > HL and abs(prevX) <= HL then
    local ay = abs(b.y)
    if b.z < GH + .15 and ay > GOAL - .22 and ay < GOAL + .22 then
      b.x = side*HL - side*.05; b.vx = -b.vx*.55; b.vy = b.vy + sgn(b.y)*2.5*(ay > GOAL and 1 or -1)
      ev(m, 'post'); m.shake = .25
      return
    end
    if ay < GOAL and b.z > GH - .15 and b.z < GH + .3 then
      b.x = side*HL - side*.05; b.vx = -b.vx*.5; b.vz = -abs(b.vz)*.5 + 1
      ev(m, 'post'); m.shake = .25
      return
    end
    if ay < GOAL and b.z < GH then
      for _, tm in ipairs(m.teams) do if tm.dir == side then goalScored(m, tm) end end
      return
    end
  end
  if abs(b.x) > HL + .3 then
    local defending
    for _, tm in ipairs(m.teams) do if tm.dir == -side then defending = tm end end
    if b.lastTeam == defending then
      M.restart(m, 'corner', defending.opp, side*(HL - .3), sgn(b.y)*(HW - .3))
    else
      if b.lastP and abs(b.y) < 12 then b.lastP.rueT = 1.7 end       -- tiro fuera: se lamenta
      M.restart(m, 'goalkick', defending, side*(HL - SMALLL), sgn(b.y)*4)
    end
    return
  end
  if abs(b.y) > HW + .3 then
    local tm = (b.lastTeam or m.teams[1]).opp
    M.restart(m, 'throw', tm, clamp(b.x, -HL + 1, HL - 1), sgn(b.y)*(HW - .1))
  end
end

local function contacts(m, dt)
  local b = m.ball
  -- entradas en plancha
  for _, p in ipairs(m.all) do
    if p.slide > .05 and b.owner ~= p then
      local d = len(b.x - p.x - p.fx*.6, b.y - p.y - p.fy*.6)
      local clean = d < 1.25 and b.z < .9 and not (b.hold) and not p.slideHit
      local o = b.owner
      if o and o.team ~= p.team and not b.hold and m.phase == 'play' and m.rules.fouls and not m.shoot
        and len(o.x - p.x - p.fx*.35, o.y - p.y - p.fy*.35) < 1.1 then
        -- llega al hombre: por detrás casi siempre es falta; de frente, solo si no toca balón (y alguna vez aunque lo toque)
        local behind = p.fx*o.fx + p.fy*o.fy > .5 and len(o.vx, o.vy) > 2
        local r = rnd()
        if (behind and r < .5) or (not clean and r < .3) or r < .03 then foul(m, p, o, behind) return end
      end
      if clean then
        local o = b.owner
        if o then o.stun = .55; o.down = .5; o.tumbleA = .34 end
        b.owner = nil
        local dx, dy = p.fx, p.fy
        b.vx, b.vy, b.vz = dx*9 + (rnd() - .5)*3, dy*9 + (rnd() - .5)*3, 1.5
        b.z = .05
        b.lastTeam, b.lastP = p.team, p
        p.kcd = .1
        p.slideHit = true
        clearPass(m)
        ev(m, 'tackle', p.team.id)
      end
    end
  end
  local o = b.owner
  if o then
    -- robo de pie
    if not b.hold then
      for _, q in ipairs(o.team.opp.players) do
        if not busy(q) and not q.gk and q.kcd <= 0 and (o.protect or 0) <= 0 then
          local d = (len(b.x - q.x, b.y - q.y) + len(o.x + o.fx*.75 - q.x, o.y + o.fy*.75 - q.y))*.5
          local isCtrl = q.team.human and q == q.team.ctrl
          if d < (isCtrl and (q.team.assist == 1 and 1.45 or (q.team.assist == 3 and 1.1 or 1.25)) or .95) then
            local rate = q.team.steal*(q.role == 'cb' and 1.3 or (q.role == 'st' and .7 or 1))*(1 + ((q.at and q.at.ta or 3) - (o.at and o.at.dr or 3))*.13)
            if q.team.human and not isCtrl then rate = rate*.3 end
            if d > .8 and not isCtrl then rate = rate*.4 end
            if rnd() < rate*dt then
              o.stun = .4
              b.owner = nil
              local dx, dy = norm(b.x - o.x, b.y - o.y)
              b.vx, b.vy = q.vx*.6 + dx*3 + (rnd() - .5)*2, q.vy*.6 + dy*3 + (rnd() - .5)*2
              b.lastTeam, b.lastP = q.team, q
              clearPass(m)
              ev(m, 'tackle', q.team.id)
              break
            end
          end
        end
      end
    end
    return
  end
  -- balón suelto: controlar, cabecear, parar
  local best, bd
  for _, p in ipairs(m.all) do
    if p.kcd <= 0 and p.stun <= 0 and p.down <= 0 and p.slide <= 0 then
      local reach = p.gk and inOwnBox(p.team, p.x, p.y) and (p.dive > 0 and 1.5 or 1.15) or .9
      local d = len(b.x - p.x, b.y - p.y)
      local zmax = p.gk and inOwnBox(p.team, p.x, p.y) and 2.7 or 2.4
      -- a la vaselina no llega el portero mientras le pasa por encima, y a los defensas les supera si va alta
      if b.chip and p.team ~= b.lastTeam then zmax = p.gk and (b.vz > -3 and .4 or 1.5) or 1.3 end
      if b.fk and not p.gk and p.team ~= b.lastTeam then zmax = 1.7 end       -- la barrera salta, pero no llega a todo
      -- a la falta directa los compañeros la dejan pasar
      if b.fk and p.team == b.lastTeam and b.vx*b.vx + b.vy*b.vy > 140 then zmax = -1 end
      if d < reach and b.z < zmax and (not bd or d < bd) then best, bd = p, d end
    end
  end
  if not best then return end
  if b.offs then
    if b.offs[best] and m.phase == 'play' then offside(m, best) return end
    if best.team ~= b.lastTeam then b.offs = nil end
  end
  local p = best
  local tm = p.team
  local sp = len(b.vx, b.vy)
  if p.gk and inOwnBox(tm, p.x, p.y) then
    local hard = sp > 18 and b.lastTeam ~= tm
    if hard then
      local stopP = tm.saveSkill*(p.dive > 0 and (bd > 1.05 and .6 or .8) or .95) - (sp - 22)*.012
      if rnd() > stopP then p.kcd = .4; ev(m, 'beaten', tm.id) return end
    end
    local catchP = clamp(1.25 - sp/34, .25, 1)*tm.saveSkill
    if hard and rnd() > catchP then
      -- despeje / parada a córner
      if b.z > 1.1 then p.punchA = .32 elseif p.dive <= 0 then p.footA = .32; p.footS = sgn(b.y - p.y) end       -- por alto, de puños; por bajo, con el pie
      local out = -sgn(b.vx)
      b.vx = out*abs(b.vx)*.35 + (rnd() - .5)*3
      b.vy = sgn(b.y + (rnd() - .5))*(5 + rnd()*7)
      b.vz = 2.5 + rnd()*2
      b.lastTeam, b.lastP = tm, p
      p.kcd = .4
      clearPass(m)
      ev(m, 'save', tm.id); m.shake = .15
      return
    end
    local catchZ = b.z
    b.owner, b.hold, b.vx, b.vy, b.vz, b.z, b.after = p, true, 0, 0, 0, 0, nil
    p.holdT, p.decide = 0, .3
    if b.lastP and b.lastP.team ~= tm and b.shotT and m.t - b.shotT < 2.5 then b.lastP.rueT = 1.5 end
    b.lastTeam, b.lastP = tm, p
    m.poss = tm
    clearPass(m)
    ev(m, 'catch', tm.id)
    if p.dive <= 0 then p.catchA = .55; p.catchHi = catchZ > .75; p.catchLow = catchZ < .3 and sp < 14 end                  -- blocaje abrazando el balón
    if tm.human then tm.ctrl = tm.players[10] end
    return
  end
  if not p.gk and sp > 16 and b.lastTeam ~= tm then
    -- balón fuerte del rival: a veces se bloquea, casi siempre pasa de largo
    if rnd() < .28 then
      b.vx, b.vy = b.vx*-.2 + (rnd() - .5)*6, b.vy*.3 + (rnd() - .5)*6
      b.vz = max(b.vz, 1 + rnd()*2)
      b.lastTeam, b.lastP = tm, p
      clearPass(m)
      ev(m, 'block', tm.id)
    end
    p.kcd = .35
    return
  end
  local gxp = oppGoalX(tm)
  local midAir = b.z > .7 and b.z <= 1.15 and abs(b.vz) > .5 and b.lastTeam == tm and b.lastP ~= p and len(gxp - p.x, p.y) < 12 and not p.gk
  if (b.z > 1.15 or midAir) and not b.thrown then
    -- cabezazo
    local dx, dy
    local hv, hz = 13, .3
    local gx = oppGoalX(tm)
    local tg = len(gx - p.x, p.y)
    if b.setPlay and tg < 18 and b.lastTeam == tm then
      -- remate de la jugada ensayada: a puerta, lejos del portero (o al lado que marque el joystick)
      local gk = tm.opp.players[1]
      local sy = (tm.human and tm.ctrl == p and abs(tm.stickY or 0) > .3) and sgn(tm.stickY) or (gk.y > 0 and -1 or 1)
      dx, dy = norm(gx - p.x, sy*(GOAL - .8) + (rnd() - .5)*1.4 - p.y); hv, hz = b.setPlay == 'near' and 20 or 17, -1.5
      if not (tm.human and not m.demo) then dx, dy = norm(gx - p.x, (rnd() - .5)*GOAL*1.7 - p.y); hv = 15.5 end      -- la máquina remata peor
    elseif tm.human and tm.ctrl == p then
      dx, dy = p.fx, p.fy
      if tg < 18 and dx*tm.dir > .2 then dx, dy = norm(gx - p.x, clamp(p.y + dy*30, -GOAL + .8, GOAL - .8) - p.y); hv, hz = 16, -1.5 end
    elseif tg < 18 then
      dx, dy = norm(gx - p.x, (rnd() - .5)*GOAL*1.6 - p.y); hv, hz = 16, -1.5          -- remate picado
    elseif (p.x*tm.dir) < -HL + 30 then
      dx, dy = norm(tm.dir*1, sgn(p.y + (rnd() - .5))*(.3 + rnd()*.5)); hv, hz = 14, 6     -- despeje alto y a banda
    else
      -- la baja a un compañero cercano que esté por delante; si no hay, la prolonga
      local best, bd
      for _, q in ipairs(tm.players) do
        if q ~= p and not q.gk then
          local d = len(q.x - p.x, q.y - p.y)
          if d > 3 and d < 16 and (q.x - p.x)*tm.dir > -2 and (not bd or d < bd) then best, bd = q, d end
        end
      end
      if best then dx, dy = norm(best.x - p.x, best.y - p.y); hv, hz = clamp(bd*1.15, 7, 13), 0
      else dx, dy = norm(tm.dir*1, (rnd() - .5)*.8) end
    end
    -- remates con estilo cerca del área rival: chilena si está de espaldas a puerta, plancha si el balón viene a media altura
    local style
    if tg < 17 and dx*tm.dir > .3 and not p.gk then
      if p.fx*tm.dir < -.25 and b.z < 1.9 then style = 'bike'; hv, hz = hv + .5, 1.2; dy = dy + (rnd() - .5)*.2
      elseif b.z < 1.45 and tg < 13 then style = 'plancha'; hv, hz = hv + .3, -.4 end
    end
    b.vx, b.vy, b.vz = dx*hv, dy*hv, hz
    b.lastTeam, b.lastP = tm, p
    p.kcd = .3
    b.curl = 0
    clearPass(m)
    ev(m, 'header', tm.id)
    if style == 'bike' then p.bikeA = .6; b.shotT = m.t; ev(m, 'shot', tm.id, .8)
    elseif style == 'plancha' then p.planchaA = .5; p.vx, p.vy = p.vx + dx*3, p.vy + dy*3
    else p.headA = .4 end
    return
  end
  if sp > 27 and rnd() < .5 then
    -- rebote en un balón muy fuerte
    b.vx, b.vy = -b.vx*.25 + (rnd() - .5)*4, -b.vy*.25 + (rnd() - .5)*4
    b.lastTeam, b.lastP = tm, p
    p.kcd = .25
    clearPass(m)
    ev(m, 'bounce')
    return
  end
  local z0 = b.z
  b.owner, b.hold, b.z, b.vz, b.curl, b.after = p, false, 0, 0, 0, nil
  b.lastTeam, b.lastP = tm, p
  p.protect = .6
  p.decide = tm.react*.6
  if m.poss ~= tm then m.poss = tm end
  clearPass(m)
  if tm.human then tm.ctrl = p end
  p.trapA = .2
  p.trapK = z0 > .85 and 'chest' or (z0 > .4 and 'thigh' or nil)
  if p.trapK then p.trapA = .32 end
  if tm.human and not m.demo then
    -- control orientado: si al recibir tienes el joystick hacia un lado, el primer toque sale hacia allí
    local sx, sy = tm.stickX or 0, tm.stickY or 0
    local sl = len(sx, sy)
    if sl > .5 then
      sx, sy = sx/sl, sy/sl
      local turn = p.fx*sx + p.fy*sy
      p.fx, p.fy = sx, sy
      p.da = nil
      local burst = p.speed*(turn < .5 and .75 or .5)
      if p.vx*sx + p.vy*sy < burst then p.vx, p.vy = sx*burst, sy*burst end
      b.x, b.y = p.x + sx*.9, p.y + sy*.9
      p.protect = .75
      p.touch = 0
      if turn < .5 then ev(m, 'orient', tm.id) end
    end
  end
  ev(m, 'control', tm.id)
end

-- el árbitro: en diagonal respecto al balón; en una falta con tarjeta corre hasta el infractor y se la enseña
local function updateRef(m, dt)
  local r, b = m.ref, m.ball
  local tx = clamp(b.x - 5, -HL + 13, HL - 13)
  local ty = clamp(b.y + (r.y > b.y and 9 or -9), -HW + 5, HW - 5)
  local spd, stop = 6.5, 2.5
  local pd = m.phase == 'foul' and m.pend
  local was = r.cardA
  r.cardA = nil
  if pd and pd.card then
    local o = pd.by
    local ux, uy = norm(r.x - o.x, r.y - o.y)
    if ux == 0 and uy == 0 then ux = 1 end
    tx, ty, spd, stop = o.x + ux*1.7, o.y + uy*1.7, m.phaseT > 1.6 and 22 or 11, .3
    if len(r.x - tx, r.y - ty) < .7 or was then
      r.cardA = pd.card
      r.cardT = (r.cardT or 0) + dt
      r.fx, r.fy = norm(o.x - r.x, o.y - r.y)
      tx, ty = r.x, r.y
    end
  else
    r.cardT = 0
    if pd then tx, ty, spd = clamp(pd.x - 3, -HL + 2, HL - 2), clamp(pd.y + 2.5, -HW + 2, HW - 2), 9 end
    if m.phase == 'restart' and m.rs and (m.rs.kind == 'penalty' or m.rs.kind == 'freekick') then
      tx, ty = clamp(m.rs.x - 4*sgn(m.rs.x), -HL + 2, HL - 2), clamp(m.rs.y + (m.rs.y > 0 and -7 or 7), -HW + 3, HW - 3)
    end
  end
  local dx, dy, d = norm(tx - r.x, ty - r.y)
  local s = d < stop and 0 or min(spd, d*2.2)
  local k = min(1, dt*5)
  r.vx, r.vy = r.vx + (dx*s - r.vx)*k, r.vy + (dy*s - r.vy)*k
  r.x, r.y = r.x + r.vx*dt, r.y + r.vy*dt
  local sp = len(r.vx, r.vy)
  if not r.cardA then
    if sp > 1.2 then r.fx, r.fy = r.vx/sp, r.vy/sp
    else local fx, fy, fd = norm(b.x - r.x, b.y - r.y); if fd > .5 then r.fx, r.fy = fx, fy end end
  end
  r.anim = r.anim + (sp > .3 and (1.3 + .17*sp) or 0)*dt*(12/2.2)
end

---------------------------------------------------------------- bucle principal
function M.minute(m)
  local f = min(1, m.clock/m.halfLen)
  return floor(f*45) + (m.half == 2 and 45 or 0) + 1
end

-- inputs[teamId] = {mx, my, a, aP, b, bP}
local SPEED = 1.14      -- ritmo general del juego
function M.update(m, dt, inputs)
  local real = dt
  dt = dt*SPEED
  m.t = m.t + dt
  m.phaseT = m.phaseT + dt
  -- la máquina cambia de actitud según el marcador y el minuto
  m.adaptT = (m.adaptT or 0) - dt
  if m.adaptT <= 0 then
    m.adaptT = 1
    local mn = M.minute(m)
    -- la máquina refresca al más cansado a partir del 60, de uno en uno
    for _, tm in ipairs(m.teams) do
      if not (tm.human and not m.demo) and mn >= 60 and tm.subsLeft > 2 and mn >= (tm.nextSub or 60) and m.phase == 'play' and not m.shoot then
        local worst, wi
        for j, p in ipairs(tm.players) do
          if not p.gk and not p.off and not p.subIn and (not worst or p.tired > worst.tired) and m.ball.owner ~= p then worst, wi = p, j end
        end
        if worst and worst.tired > .45 then
          local want = (worst.role == 'cb' or worst.role == 'fb') and 'd' or ((worst.role == 'cm') and 'm' or 'a')
          local bi
          for k, sb in ipairs(tm.bench) do if not sb.used and (sb.role == want or not bi) then bi = (sb.role == want or not bi) and k or bi; if sb.role == want then break end end end
          if bi then M.substitute(m, tm, wi, bi) end
        end
        tm.nextSub = mn + 9
      end
    end
    for _, tm in ipairs(m.teams) do
      if not tm.human or m.demo then
        local d = m.score[tm.id] - m.score[tm.opp.id]
        local want = tm.baseStyle
        if d < 0 and mn >= 60 then want = 'ofensivo'
        elseif d > 0 and mn >= 72 and d <= 2 then want = 'defensivo'
        elseif d >= 3 then want = 'equilibrado' end
        if want ~= tm.styleName then
          local keep = {}
          for j, p in ipairs(tm.players) do keep[j] = p.run end
          M.setTactics(tm, nil, want)
          for j, p in ipairs(tm.players) do p.run = keep[j] end
          ev(m, 'tactic', tm.id, want)
        end
      end
    end
  end
  m.shake = max(0, m.shake - dt)
  local b = m.ball
  inputs = inputs or {}
  updateRef(m, dt)

  if m.phase == 'goal' then
    -- el balón muere en la red, los jugadores celebran
    b.vx, b.vy = b.vx*(1 - dt*5), b.vy*(1 - dt*5)
    ballLoose(m, dt)
    b.x = clamp(b.x, -HL - 1.8, HL + 1.8); b.y = clamp(b.y, -GOAL + .2, GOAL - .2)
    if b.z > GH - .2 then b.z, b.vz = GH - .2, 0 end
    local cb = m.celeb
    for _, p in ipairs(m.all) do
      if cb and p == cb.p then
        -- el goleador: carrera hacia el córner con los brazos en cruz y, al final, de rodillas (o salta en el sitio)
        local t = m.phaseT
        if cb.kind == 3 then p.tvx, p.tvy = 0, 0; p.celebK = nil
        elseif t < (cb.kind == 1 and 1.5 or .7) then
          moveTo(p, (HL - 5)*p.team.dir, cb.side*(HW - 7), .95, 1); p.celebK = 'plane'
          if len(p.tvx, p.tvy) > .5 then p.fx, p.fy = norm(p.tvx, p.tvy) end
        else
          p.celebK = 'knees'
          p.tvx, p.tvy = p.vx*.2, p.vy*.2
        end
      elseif p.team == m.scorer and not p.gk then
        local cx, cy = (HL - 12)*p.team.dir, 0
        if cb then cx, cy = cb.p.x, cb.p.y elseif b.lastP and b.lastP.team == p.team then cx, cy = b.lastP.x, b.lastP.y end
        -- piña: todos a por el goleador
        moveTo(p, cx + cos(p.idx*1.9)*1.5, cy + sin(p.idx*1.9)*1.5, cb and 1 or .8, .8)
      else p.tvx, p.tvy = 0, 0 end
      p.stun, p.slide = 0, 0
      if not p.gk then p.dive = 0 end       -- el portero batido termina su estirada y se queda en el suelo
    end
    updatePlayers(m, dt)
    if m.phaseT > 2.8 then
      if m.half == 2 and m.clock >= m.halfLen then M.endHalf(m) else M.kickoff(m, m.scorer.opp.id) end
    end
    return
  end
  if m.phase == 'foul' then
    -- juego parado: tarjeta si toca y a sacar
    local pd = m.pend
    b.vx, b.vy = b.vx*(1 - dt*4), b.vy*(1 - dt*4)
    ballLoose(m, dt)
    for _, p in ipairs(m.all) do p.tvx, p.tvy = 0, 0 end
    updatePlayers(m, dt)
    if (pd.card and ((m.ref.cardT or 0) > 1.9 or m.phaseT > 5)) or (not pd.card and m.phaseT > 1.1) then
      if pd.card == 'red' or pd.card == 'red2' then
        pd.by.off = true
        m.reds = m.reds or {0, 0}
        m.reds[pd.by.team.id] = m.reds[pd.by.team.id] + 1
      end
      m.pend = nil
      for _, p in ipairs(m.all) do p.down, p.stun, p.slide = 0, 0, 0 end
      if pd.kind == 'penalty' then M.restart(m, 'penalty', pd.team, oppGoalX(pd.team) - pd.team.dir*11, 0)
      else M.restart(m, 'freekick', pd.team, pd.x, pd.y) end
    end
    return
  end
  if m.phase == 'half' then
    if m.phaseT > 2.6 then
      m.half = 2; m.clock = 0
      for _, q in ipairs(m.all) do q.dist, q.sta = q.dist*.6, 1 end     -- el descanso recupera
      for _, tm in ipairs(m.teams) do tm.dir = -tm.dir end
      M.kickoff(m, 2)
    end
    return
  end
  if m.phase == 'end' then return end

  if m.shoot then
    local sh = m.shoot
    if m.phase == 'play' then
      if not sh.kicked then sh.kicked = true; sh.taker.stun = 5 end
      sh.t = sh.t + dt
      if not sh.res and (sh.t > 3.2 or (b.owner and b.owner ~= sh.taker)) then sh.res = 'miss' end
      if sh.res then
        sh.wait = (sh.wait or 0) + dt
        if sh.wait > 1.5 then
          local k = sh.turn
          sh.n[k] = sh.n[k] + 1
          if sh.res == 'goal' then sh.goals[k] = sh.goals[k] + 1 end
          sh.log[k][#sh.log[k]+1] = sh.res == 'goal'
          local a, c, ka, kc = sh.goals[1], sh.goals[2], sh.n[1], sh.n[2]
          local ra, rc = max(0, 5 - ka), max(0, 5 - kc)
          if a > c + rc or c > a + ra or (ka == kc and ka >= 5 and a ~= c) then
            m.pens = {a, c}
            m.phase, m.phaseT = 'end', 0
            b.owner = nil
            ev(m, 'whistle3')
            return
          end
          sh.turn = 3 - k
          M.nextPen(m)
        end
      end
    end
  else
    m.clock = m.clock + real
  end
  if not m.shoot and m.clock >= m.halfLen and m.phase == 'play' and not (b.owner == nil and abs(b.x) > HL - 20 and len(b.vx, b.vy) > 12) then
    M.endHalf(m) return
  end

  predictBall(m)
  -- saques: el lanzador llega al balón y lo recoge
  if m.phase == 'restart' then
    local rs = m.rs
    rs.t = rs.t + dt
    local tk = rs.taker
    if not rs.ready then
      local sx, sy = restartSpot(m)
      local slow = rs.kind == 'penalty' or rs.kind == 'freekick'
      if (len(tk.x - sx, tk.y - sy) < .35 and (not slow or rs.t > 1.0)) or rs.t > (slow and 3 or 2.2) + (rs.far or 0) then
        tk.x, tk.y = sx, sy
        tk.vx, tk.vy, tk.tvx, tk.tvy = 0, 0, 0, 0          -- llega y se queda clavado (si no, seguía con el impulso y se iba patinando)
        rs.ready = true
        b.owner, b.hold = tk, true
        tk.decide = rs.kind == 'kickoff' and .5 or (slow and 1.3 or .65)
        tk.holdT = 0
        local _, _, ix, iy = restartSpot(m)
        tk.fx, tk.fy = ix, iy
      end
    elseif tk.team.human and not m.demo then
      tk.holdT = tk.holdT + dt
      if tk.holdT > 6 then tk.decide = 0; carrierAI(m, tk, dt) end
    end
  end

  for _, tm in ipairs(m.teams) do
    tm.switchCd = max(0, tm.switchCd - dt)
    if tm.passTo then tm.passT = tm.passT + dt; if tm.passT > 2.2 then tm.passTo = nil end end
    if tm.human and not m.demo then
      if (not b.owner or b.owner.team ~= tm) and tm.switchCd <= 0 and not tm.passTo and m.phase == 'play' then M.switchPlayer(m, tm, false) end
      if b.owner and b.owner.team == tm and not b.owner.gk then tm.ctrl = b.owner end
    end
  end
  for _, tm in ipairs(m.teams) do teamAI(m, tm, dt) end
  for _, tm in ipairs(m.teams) do
    if tm.human and not m.demo then
      humanControl(m, tm, inputs[tm.id] or {}, dt)
      -- en un saque del rival, tu jugador también guarda la distancia: se aparta solo si está encima del que saca
      local rs, c = m.phase == 'restart' and m.rs, tm.ctrl
      if rs and c and rs.team ~= tm and rs.kind ~= 'kickoff' and rs.kind ~= 'penalty' and not m.shoot then
        local far = rs.kind == 'freekick' and 8.5 or 6
        local dx, dy, d = norm(c.x - rs.x, c.y - rs.y)
        if d < far then
          if d < .1 then dx, dy = tm.dir*-1, 0 end
          if abs(c.y + dy) > HW - .5 then dy = -sgn(rs.y)*.6; dx = dx ~= 0 and sgn(dx) or -tm.dir end       -- junto a la banda, hacia dentro
          dx, dy = norm(dx, dy)
          c.tvx, c.tvy = dx*c.speed*.8, dy*c.speed*.8
        end
      end
    end
  end
  updatePlayers(m, dt)
  if m.phase == 'restart' and m.rs and m.rs.ready and b.owner == m.rs.taker and b.hold then
    -- el que saca no se mueve del sitio hasta que saca
    local tk = m.rs.taker
    local sx, sy = restartSpot(m)
    tk.x, tk.y, tk.vx, tk.vy = sx, sy, 0, 0
  end

  -- balón
  local px, py = b.x, b.y
  if b.owner then
    local p = b.owner
    if m.phase == 'restart' and m.rs and m.rs.kind == 'throw' and b.hold then
      b.x, b.y, b.z = m.rs.x, m.rs.y, 1.9                    -- saque de banda: balón sobre la cabeza, dentro de la línea
    elseif p.gk and b.hold then
      b.x, b.y, b.z = p.x + p.fx*.35, p.y + p.fy*.35, 1.0
    else
      -- conducción a toques: el balón sale por delante con cada toque y el jugador lo alcanza; al esprintar se separa más
      local reach = .75
      if not b.hold then
        local sp = len(p.vx, p.vy)
        local r = sp/(p.base or 9)
        local t0 = p.touch or 0
        p.touch = (t0 + dt*(1.5 + sp*.2)) % 1
        if p.touch < t0 and sp > 3 then ev(m, 'touch', sp) end
        reach = .6 + ((r > .7 and .5 or .22) + (5 - (p.pace or 3))*.03)*min(1, r)*(1 - p.touch)
        if (p.protect or 0) > 0 then reach = .6 end
      end
      local tx, ty = p.x + p.fx*reach, p.y + p.fy*reach
      local k = min(1, dt*(b.hold and 30 or 14))
      b.x, b.y = b.x + (tx - b.x)*k, b.y + (ty - b.y)*k
      b.z = 0
    end
    b.vx, b.vy, b.vz = p.vx, p.vy, 0
    b.rot = b.rot + len(p.vx, p.vy)*dt*2.5
  else
    -- aftertouch del jugador humano que acaba de golpear
    local a = b.after
    if a then
      a.t = a.t - dt
      local inp = inputs[a.p.team.id]
      if a.t <= 0 or not inp then b.after = nil
      else
        local mx, my = inp.mx or 0, inp.my or 0
        -- el efecto solo cuenta desde que mueves el joystick después de golpear: seguir apuntando igual no tuerce el balón
        if not a.free then
          local l0, l1 = len(a.sx or 0, a.sy or 0), len(mx, my)
          if l0 < .3 then a.free = l1 > .3
          elseif l1 < .3 or (mx*a.sx + my*a.sy)/(l0*l1) < .8 then a.free = true end
          if not a.free or l0 >= .3 then mx, my = 0, 0 end        -- el fotograma del cambio aún no cuenta si venías apuntando
        end
        local perp = mx*-a.dy + my*a.dx
        local along = mx*a.dx + my*a.dy
        b.curl = clamp(b.curl + perp*4.2*dt, -1.4, 1.4)
        if along < -.4 and (b.z > 0 or len(b.vx, b.vy) > 15) then b.vz = b.vz + 7*dt; if b.z <= 0 then b.z = .02 end end
        if along > .4 and b.z > .2 then b.vz = b.vz - 6*dt end
      end
    end
    ballLoose(m, dt)
    b.rot = b.rot + len(b.vx, b.vy)*dt*2.5
  end
  if m.phase == 'play' then
    contacts(m, dt)
    checkBounds(m, px, py)
  end
end

-- tanda de penaltis: lanza siempre a la misma portería, un equipo cada vez
function M.nextPen(m)
  local sh = m.shoot
  local tm = m.teams[sh.turn]
  tm.dir, tm.opp.dir = 1, -1
  sh.res, sh.t, sh.kicked, sh.wait = nil, 0, false, nil
  local order = {10, 11, 9, 8, 7, 6, 5, 4, 3, 2, 1}
  local taker
  for i = 0, 10 do
    local q = tm.players[order[(sh.n[sh.turn] + i) % 11 + 1]]
    if not taker and not q.off then taker = q end
  end
  sh.taker = taker
  for _, p in ipairs(m.all) do
    p.stun, p.down, p.slide, p.dive, p.vx, p.vy, p.tvx, p.tvy, p.kcd = 0, 0, 0, 0, 0, 0, 0, 0, 0
    if p.gk then p.x, p.y = (p.team == tm and -HL + 1 or HL - .5), 0
    else p.x, p.y = (p.team == tm and -3 or 3), (p.idx - 6)*1.7 end
    p.fx, p.fy = 1, 0
  end
  taker.x, taker.y = HL - 15, 0
  M.restart(m, 'penalty', tm, HL - 11, 0, taker)
end

function M.startShootout(m)
  m.shoot = {goals={0, 0}, n={0, 0}, log={{}, {}}, turn=1, t=0}
  for _, tm in ipairs(m.teams) do tm.charge, tm.bHold, tm.passTo = nil, nil, nil end
  ev(m, 'shootout')
  M.nextPen(m)
end

function M.endHalf(m)
  if m.half == 2 and m.rules.shootout and m.score[1] == m.score[2] and not m.shoot then
    ev(m, 'whistle2')
    M.startShootout(m)
    return
  end
  if m.half == 1 then
    m.phase, m.phaseT = 'half', 0
    ev(m, 'whistle2')
  else
    m.phase, m.phaseT = 'end', 0
    ev(m, 'whistle3')
  end
  m.ball.owner = nil
  for _, tm in ipairs(m.teams) do tm.charge = nil end
end

return M
