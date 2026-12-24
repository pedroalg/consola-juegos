-- Personajes: fotogramas renderizados, bufanda con física y partículas.
local g = love.graphics
local D = require 'dibujo'
local sin, cos, abs, max, min, floor = math.sin, math.cos, math.abs, math.max, math.min, math.floor
local A = {}
function A.shadow(x, y, r, a) g.setColor(.01, .01, .04, a); g.draw(D.soft, x, y, 0, r/64, r*.2/64, 64, 64) end
---------------------------------------------------------------- bufanda: dos cintas de nudos con inercia y viento
local sets, sc = {}, {}
local N, SEG = 7, 2.2
function A.resetScarf() sets = {} end
local SCOL = {gato={.86, .13, .15}, nube={.13, .62, .58}}
function A.scarf(nx, ny, face, t, wind, step)
  for r = 1, 2 do
    local s = sc[r]
    if not s or abs(s[1].x-nx)+abs(s[1].y-ny) > 60 then s = {}; for i = 1, N do s[i] = {x=nx-face*i*2, y=ny+i, px=nx-face*i*2, py=ny+i} end sc[r] = s end
    for _ = 1, step do
      s[1].x, s[1].y = nx, ny+(r-1)*1
      for i = 2, N do local p = s[i]; local vx, vy = (p.x-p.px)*.90, (p.y-p.py)*.90; p.px, p.py = p.x, p.y
        p.x = p.x+vx-face*.10-(wind or 0)*(.08+.08*sin(t*5+i*.7+r)); p.y = p.y+vy+.055+sin(t*7+i*.9+r*2)*.035*(1+(wind or 0)*2) end
      for _ = 1, 4 do for i = 2, N do local a, b = s[i-1], s[i]; local dx, dy = b.x-a.x, b.y-a.y; local d = math.sqrt(dx*dx+dy*dy)+1e-6; local k = (d-SEG*(r == 1 and 1 or .78))/d; if i == 2 then b.x, b.y = b.x-dx*k, b.y-dy*k else a.x, a.y = a.x+dx*k*.5, a.y+dy*k*.5; b.x, b.y = b.x-dx*k*.5, b.y-dy*k*.5 end end end
    end
  end
end
function A.drawScarf()
  for r = 2, 1, -1 do local s = sc[r]; if s then
    local prev
    for pass = 1, 2 do prev = nil
      for i = 1, N do
        local a, b = s[max(1, i-1)], s[min(N, i+1)]; local dx, dy = b.x-a.x, b.y-a.y; local d = math.sqrt(dx*dx+dy*dy)+1e-6; local w = (.8+i*.13)+(pass == 1 and .35 or 0); local nx, ny = -dy/d*w, dx/d*w; local p = s[i]
        if prev then local sh = pass == 1 and .28 or (.62+.38*sin(i*1.4+(p.x-prev[5])*.5))*(r == 1 and 1 or .75); if pass == 1 then g.setColor(A.sc[1]*.24, A.sc[2]*.2, A.sc[3]*.3) else local c = A.sc; g.setColor(c[1]*sh+.04, c[2]*sh+.03, c[3]*sh+.03) end; g.polygon('fill', prev[1], prev[2], p.x+nx, p.y+ny, p.x-nx, p.y-ny, prev[3], prev[4]) end
        prev = {p.x+nx, p.y+ny, p.x-nx, p.y-ny, p.x}
      end end
  end end
end
---------------------------------------------------------------- Bigotes
function A.cat(x, y, face, an, at, o)
  o = o or {}; local C = o.k or 'gato'; if not D.data.anim[C] then C = 'gato' end
  local key = o.id or C; sets[key] = sets[key] or {}; sc = sets[key]; A.sc = SCOL[C]
  if an == 'down' then an = 'hurt'; at = 0; o.r = -1.45*face; y = y-5; o.scarf = nil end
  local i = o.cyc and floor(o.cyc*#D.data.anim[C][an].f)+1 or D.at(C, an, at); if an == 'turn' then i = max(1, 3-floor(at/2.4)) end
  local f = D.data.anim[C][an].f[i]; local sq = o.sq or 0; local sx, sy = face*(1+sq), 1-sq
  if o.scarf then A.scarf(x+(f[8]-2.2)*sx, y+(f[9]+2.6)*sy, face, o.t or 0, o.wind, o.scarf) end
  g.setColor(o.c or {1, 1, 1}); if o.scarf and an ~= 'climb' then A.drawScarf(); g.setColor(o.c or {1, 1, 1}) end
  D.frame(C, an, i, x, y, sx, sy, o.r)
  if o.scarf and an == 'climb' then A.drawScarf() end
  if o.white then g.setBlendMode('add'); g.setColor(1, 1, 1, o.white); D.frame(C, an, i, x, y, sx, sy, o.r); g.setBlendMode('alpha') end
end
local DOG = {idle='idle', walk='walk', sniff='sniff', alert='alert', run='run', bark='bark', warn='warn', lunge='lunge', stun='stun'}
local RAT = {idle='idle', walk='run', run='run', warn='warn', hop='hop', stun='idle', roll='roll', sniff='idle'}
function A.enemy(e, t)
  local a = (e.t == 'dog' or e.t == 'boss') and DOG[e.an] or e.t == 'rat' and RAT[e.an] or e.an or 'fly'
  local set = D.data.anim[e.kind]; if not set then return end
  if not set[a] then a = a == 'hop' and 'run' or a == 'roll' and 'run' or a == 'glide' and 'fly' or 'idle' end
  if not set[a] then a = next(set) end
  local x, y = e.x+e.w/2, e.y+e.h; local k = e.t == 'rat' and 1.12 or e.t == 'boss' and 1.9 or 1; local r = 0
  if e.t == 'fly' then y = e.y+e.h+(e.s == 'perch' and 0 or 4) end
  if e.dead then r = e.rot or 0; y = y-e.h/2 end
  -- patas al ritmo de la distancia recorrida
  local cy = e.t == 'boss' and (a == 'run' and 92 or a == 'walk' and 28) or e.t == 'dog' and (a == 'run' and 50 or a == 'walk' and 15 or a == 'sniff' and 11) or e.t == 'rat' and (a == 'run' and 17 or a == 'roll' and 26)
  local i = cy and floor((e.dist or 0)/cy%1*#set[a].f)+1 or D.at(e.kind, a, e.at)
  g.setColor(1, 1, 1, e.fade or 1)
  local sx = e.dir*k; if e.dead then D.frame(e.kind, a, i, x, y+e.h/2, sx, -k, 0) else D.frame(e.kind, a, i, x, y+(e.t == 'fly' and e.s == 'perch' and 3 or 0), sx, k, r) end
  if e.hit > 0 then g.setBlendMode('add'); g.setColor(1, 1, 1, e.hit/8); D.frame(e.kind, a, i, x, y, sx, k, r); g.setBlendMode('alpha') end
end
function A.vecina(e, t)
  local x, y = e.x+7, e.y+22
  if e.dead then g.setColor(1, 1, 1); D.pz('v_shut', x, y, 1) return end
  if e.show <= 0 then return end
  local up = min(1, (84-e.show)/10, e.show/8); local an = e.an or 'look'; if not D.data.anim.vecina[an] then an = 'look' end
  g.stencil(function() g.rectangle('fill', x-26, y-60, 52, 60) end, 'replace', 1); g.setStencilTest('greater', 0)
  g.setColor(1, 1, 1); D.frame('vecina', an, D.at('vecina', an, e.at), x, y+2+(1-up)*20, 1, 1); g.setStencilTest()
end
function A.pot(x, y, r) g.setColor(1, 1, 1); D.pz('o_pot', x, y, .72, .72, r) end
function A.crate(x, y, r) g.setColor(1, 1, 1); D.pz('o_crate', x+7, y+7, 1, 1, r or 0) end
function A.fish(x, y, t) g.setColor(1, 1, 1); D.frame('pez', 'spin', floor(t*13+x*.05)%16+1, x+6, y+sin(t*3+x)*1.4+11, .92, .92) end
function A.gold(x, y, t) if D.data.anim.pezoro then g.setColor(1, 1, 1); D.frame('pezoro', 'spin', floor(t*15+x*.05)%16+1, x+6, y+sin(t*2.6+x)*1.6+12, 1.15, 1.15) end end
function A.milk(x, y, t) g.setColor(1, 1, 1); D.pz('o_milk', x+3, y+12+sin(t*3+x)*1.2, .9, .9, sin(t*1.8)*.08) end
function A.heart(x, y, s, on) if on then g.setColor(1, 1, 1) else g.setColor(.12, .1, .22, .8) end D.frame('corazon', 'spin', 1, x, y+8*s, s, s) end
---------------------------------------------------------------- partículas (sólidas antes de la luz, brillantes después)
function A.part(p, lit)
  local a = min(1, p.l/p.m*1.6)
  if p.kind == 'dust' then if not lit then g.setColor(.85, .82, .86, .34*a); local s = (3+6*(1-p.l/p.m))*p.s; g.draw(D.soft, p.x, p.y, 0, s/64, s/64, 64, 64) end
  elseif p.kind == 'clay' then if not lit then g.setColor(.72, .36, .2, a); g.push(); g.translate(p.x, p.y); g.rotate(p.r); g.polygon('fill', -1.8*p.s, 1*p.s, 0, -1.7*p.s, 1.8*p.s, .9*p.s); g.pop() end
  elseif p.kind == 'leaf' then if not lit then g.setColor(.3, .6, .25, a); g.ellipse('fill', p.x, p.y, 1.8*p.s, .8*p.s) end
  elseif p.kind == 'feather' then if not lit then g.setColor(.5, .5, .62, a); g.push(); g.translate(p.x, p.y); g.rotate(p.r*.4); g.ellipse('fill', 0, 0, 2.8*p.s, .8*p.s); g.pop() end
  elseif p.kind == 'tuft' then if not lit then g.setColor(.92, .74, .52, a*.9); g.push(); g.translate(p.x, p.y); g.rotate(p.r*.5); g.polygon('fill', -2.4*p.s, .2, 0, -.7, 2.6*p.s, 0, 0, .7); g.pop() end
  elseif lit then
    if p.kind == 'flash' then D.glow('#ffffff', p.x, p.y, 8+(9-p.l)*4, p.l/9); g.setColor(1, .95, .7, p.l/9); g.setLineWidth(1); for i = 0, 5 do local q = i*1.05+p.r; local r0, r1 = 5+(9-p.l)*1.2, 9+(9-p.l)*2.2; g.line(p.x+cos(q)*r0, p.y+sin(q)*r0, p.x+cos(q)*r1, p.y+sin(q)*r1) end
    else local c = p.kind == 'star' and '#ffe27a' or '#9adcff'; if p.kind == 'spark' then D.glow(c, p.x, p.y, 3.4*p.s, .9*a) else D.glow(c, p.x, p.y, 4.4*p.s, a) end g.setColor(1, 1, 1, a); g.circle('fill', p.x, p.y, .55*p.s, 6) end
  end
end
return A
