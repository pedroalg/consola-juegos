-- hojas de posturas: solo las figuras, sin decorado
require 'juego'
local G, A = require 'game', require 'art'
local lg = love.graphics
local load0 = love.load
function love.load()
  load0(); love.math.setRandomSeed(1); math.randomseed(3)
  local OUT = {}
  local CW, CH = 190, 150
  local function sheet(name, rows)
    local cols = 0; for _, r in ipairs(rows) do cols = math.max(cols, #r) end
    local cv = lg.newCanvas(cols*CW, #rows*CH, {msaa=0})
    lg.setCanvas({cv, stencil=true}); lg.clear(0.62, 0.55, 0.47, 1)
    for i, r in ipairs(rows) do for j, f in ipairs(r) do
      lg.push('all'); lg.translate((j-1)*CW, (i-1)*CH); lg.setScissor((j-1)*CW, (i-1)*CH, CW, CH)
      lg.setColor(0.3, 0.25, 0.2); lg.line(0, CH-18, CW, CH-18); lg.line(CW-1, 0, CW-1, CH)
      lg.translate(CW*0.42, CH-18)
      for _, s in ipairs(f) do lg.push(); lg.translate(s.dx, s.dy); A.fighter(s.e); lg.pop() end
      lg.pop()
    end end
    lg.setCanvas(); cv:newImageData():encode('png', name..'.png')
  end
  local function snap(e, ref)
    local c = {}; for k, v in pairs(e) do c[k] = v end
    if e.cape then c.cape = {}; for i, q in ipairs(e.cape) do c.cape[i] = {x=q.x, y=q.y, px=q.px, py=q.py} end end
    return {e=c, dx=-(ref or e).x-14, dy=-(ref or e).y-90}
  end
  local DT = 1/60
  local function hero(setup, frames, every, tick)
    G.reset(); G.enemies = {}; local p = G.p; p.x = 1000; p.y = 1000; p.face = 1; p.ground = true; p.animT = 2; p.calmT = 0
    for i = 1, 30 do p.animT = p.animT + DT; A.animate(p, DT); A.updateCape(p, DT, i*DT) end
    setup(p); local r = {}
    for i = 0, frames-1 do
      p.animT = p.animT + DT; if tick then tick(p, i) end
      A.animate(p, DT); A.updateCape(p, DT, i*DT)
      if i % every == 0 then r[#r+1] = {snap(p)} end
    end
    return r
  end
  local function atk(n, v, dur, n2) return hero(function(p) p.atk = {n=n, v=v, t=0, dur=dur}; if n == 'air' then p.ground = false; p.vy = 0; p.airT = 0.2 end end, 24, 2, function(p) if p.atk then p.atk.t = p.atk.t + DT; if p.atk.t > dur then p.atk = nil end end end) end
  sheet('h1', {atk(1,0,.26), atk(1,1,.26), atk(1,2,.26), atk(1,'run',.26), atk(2,1,.26), atk(2,2,.26)})
  sheet('h2', {atk(3,1,.4), atk(3,2,.4), atk(3,'resp',.4), atk('air',1,.26),
    hero(function(p) p.ground = false; p.vy = -600; p.flipT = 0.38; p.airT = 0.3 end, 28, 2, function(p) p.flipT = math.max(0, p.flipT-DT); p.vy = p.vy + 30 end),
    hero(function(p) p.crouchT = 0.32 end, 24, 2, function(p) p.crouchT = math.max(0, p.crouchT-DT) end)})
  local function T(k, d) return function(p) p[k] = math.max(0, p[k]-DT) end end
  sheet('h3', {hero(function(p) p.clashT = .26 end, 24, 2, T('clashT')), hero(function(p) p.guarding = true; p.blockT = .16 end, 24, 2, T('blockT')),
    hero(function(p) p.hurtT = .32; p.hurtN = 2 end, 24, 2, T('hurtT')), hero(function(p) p.hurtT = .32; p.hurtBack = true end, 24, 2, T('hurtT')),
    hero(function(p) p.foeDir = 1; p.vx = 430 end, 36, 3, function(p) p.runPh = (p.runPh or 0) + 430*DT/27 end),
    hero(function(p) p.foeDir = 1 end, 420, 35)})
  local function foe(d, st, setup, frames, every)
    G.reset(); G.enemies = {}; G.p.x = 1100; d.x = 1000; d.y = 1000; d.minX = 0; d.maxX = 3000
    local e = G.addEnemy(d); e.face = 1; e.state = 'chase'; e.x = 1000; e.y = 910; e.ground = true; e.alert = 0
    if d.skin then e.skin = d.skin end
    for i = 1, 25 do e.animT = e.animT + DT; A.animate(e, DT) end
    e.state = st; e.t = 0; if setup then setup(e) end; local r = {}
    for i = 0, frames-1 do
      e.animT = e.animT + DT; e.t = e.t + DT; if e.tick then e.tick(e) end
      e.clashT = math.max(0, (e.clashT or 0)-DT)
      if st == 'windup' and e.state == 'windup' and e.t > 0.45 then e.state = 'strike'; e.t = 0 elseif e.state == 'strike' and e.t > 0.3 then e.state = 'recover'; e.t = 0 end
      A.animate(e, DT); if e.kind == 'elite' then A.updateCape(e, DT, i*DT) end
      if i % every == 0 then r[#r+1] = {snap(e)} end
    end
    return r
  end
  local function w(d, v) return foe(d, 'windup', function(e) e.wind = .45; e.atkN = v end, 80, 6) end
  sheet('e1', {w({kind='monk'},0), w({kind='monk'},1), w({kind='monk'},2), w({kind='elite'},3), w({kind='halberd'},1), w({kind='guard',sub='thug'},0)})
  local function dk(d, k) return foe(d, 'dead', function(e) e.deathKind = k end, 56, 4) end
  sheet('e2', {dk({kind='guard'},4), dk({kind='guard'},5), dk({kind='guard'},6),
    foe({kind='guard'}, 'hurt', function(e) e.hitN = 3 end, 14, 1), foe({kind='guard'}, 'hurt', function(e) e.hitN = 2 end, 14, 1), foe({kind='guard'}, 'hurt', function(e) e.hitN = 'h' end, 14, 1)})
  local function bl(d, n) return foe(d, 'block', function(e) e.hitN = n end, 14, 2) end
  local function join(a, b) for _, v in ipairs(b) do a[#a+1] = v end return a end
  sheet('e3', {join(bl({kind='guard'},1), bl({kind='guard'},3)), join(bl({kind='monk'},1), bl({kind='monk'},2)),
    foe({kind='sailor'}, 'aim', function(e) e.atkN = 1; e.tick = function(e) if e.state == 'aim' and e.t > .6 then e.state = 'reload'; e.t = 0 end end end, 84, 6),
    foe({kind='sailor'}, 'aim', function(e) e.atkN = 0; e.tick = function(e) if e.state == 'aim' and e.t > .6 then e.state = 'reload'; e.t = 0 end end end, 84, 6),
    foe({kind='archer'}, 'reload', nil, 84, 6),
    foe({kind='guard'}, 'chase', function(e) e.vx = -100; e.ring = true; e.tick = function(e) e.runPh = e.runPh - 100*DT/27 end end, 56, 4),
    foe({kind='monk'}, 'chase', nil, 210, 15)})
  local B = {{kind='elite',sub='lujan'},{kind='elite',sub='nuno',skin='nuno'},{kind='elite',sub='serrana',skin='serrana'},{kind='elite',sub='twin',skin='gil'},{kind='halberd',sub='twin',skin='blas',sc=1.13},{kind='elite',sub='mondragon',skin='mondragon'},{kind='halberd',sub='vogel',skin='vogel',sc=1.2}}
  local rows = {}; for _, d in ipairs(B) do rows[#rows+1] = foe(d, 'chase', nil, 330, 24) end
  sheet('e4', rows)
  love.event.quit()
end
