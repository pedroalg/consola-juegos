-- Bigotes: noche en el barrio · versión HD para LÖVE 11
io.stdout:setvbuf('no')
if os.getenv('DEV') then love.errorhandler = function(m) print('ERR', m, debug.traceback()) return function() return 1 end end end
local L, G, Snd = require 'level', require 'game', require 'sound'
local Coop, Hist = require 'coop', require 'historia'
local D, Scene, A
local g = love.graphics
local I, TS, GYP = G.I, L.TS, L.GY*L.TS
local TH -- tema del nivel actual (de scene.lua)
local VH = 180
local web = love.system.getOS() == 'Web'
local mobile = love.system.getOS() == 'iOS' or love.system.getOS() == 'Android' or os.getenv('MOB') ~= nil
local fonts, scene, b1, b2, blur, final = {}, nil, nil, nil, nil, nil
local sframe = 0
local S, sx, sy, scaleOut, acc, time, portrait = 4, 0, 0, 1, 0, 0, false
-- con el aparato de pie, los menús usan un lienzo de 200 de ancho y alto V.H dentro del área segura (escala V.k)
local V = {on=false, k=1, x=0, y=0, H=340}

---------------------------------------------------------------- entrada: teclado, mando y pantalla táctil
local bind = {left={'left','a'}, right={'right','d'}, up={'up','w'}, down={'down','s'}, jump={'space','z','k'}, act={'x','j','c','lshift','rshift'}, start={'return','kpenter'}, pause={'p','escape'}, mute={'m'}}
local pads = {left={'dpleft'}, right={'dpright'}, up={'dpup'}, down={'dpdown'}, jump={'a'}, act={'x','b'}, start={'start'}, pause={'start'}, mute={'back'}}
local pressed, touches, tap = {}, {}, false
local showPad = mobile
local names = {'left','right','up','down','jump','act','start','pause','mute'}
function love.keypressed(k) showPad = false for a, l in pairs(bind) do for _, q in ipairs(l) do if q == k then pressed[a] = true end end end if k == 'f' or k == 'f11' then love.window.setFullscreen(not love.window.getFullscreen()) end end
function love.gamepadpressed(_, b) showPad = false for a, l in pairs(pads) do for _, q in ipairs(l) do if q == b then pressed[a] = true end end end end
local function buttons()
  local w, h = g.getDimensions()
  local sl, st, sw, shh = 0, 0, w, h
  if love.window.getSafeArea then sl, st, sw, shh = love.window.getSafeArea() end
  local u = math.min(math.min(w, h)/100, 4.2) -- tope: en iPad no crecen más que en un móvil
  local b = st+shh-4*u
  local r = 9.5*u
  if portrait then r = 8.8*u; b = b-14*u end
  local cx, cy, rx = sl+3*u+r*2.45, b-r*2.45, sl+sw-4*u
  local ax, ay = portrait and 2.5 or 4.1, portrait and 4.1 or 1.9
  return {
    {a='left', x=cx-r*1.45, y=cy, r=r, d=math.pi}, {a='right', x=cx+r*1.45, y=cy, r=r, d=0},
    {a='up', x=cx, y=cy-r*1.45, r=r, d=-math.pi/2}, {a='down', x=cx, y=cy+r*1.45, r=r, d=math.pi/2},
    {a='jump', x=rx-r*1.35, y=b-r*1.35, r=r*1.35, txt='Saltar'}, {a='act', x=rx-r*ax, y=b-r*ay, r=r*1.15, txt=G.pl and G.pl.carry and 'Lanzar' or 'Zarpa'},
    {a='pause', x=rx-5*u, y=st+(portrait and 7 or 14)*u, r=5*u, txt='II'},
  }
end
local function hit(x, y)
  local best, bd
  for _, b in ipairs(buttons()) do
    local d = math.sqrt((x-b.x)^2+(y-b.y)^2)/b.r
    if d < 1.35 and (not bd or d < bd) then best, bd = b.a, d end
  end
  return best
end
function love.touchpressed(id, x, y) showPad = true
  if G.st == 'title' then local w = g.getWidth(); if x < w*.3 then pressed.left = true elseif x > w*.7 then pressed.right = true else tap = true end return end
  if G.st ~= 'play' then tap = true return end
  local a = hit(x, y); touches[id] = a or 'none'; if a then pressed[a] = true end end
function love.touchmoved(id, x, y) if touches[id] then local a = hit(x, y); if a and a ~= touches[id] and a ~= 'pause' then touches[id] = a; pressed[a] = true end end end
function love.touchreleased(id) touches[id] = nil end
function love.mousepressed(x, y, _, istouch) if not istouch and G.st ~= 'play' then tap = true end end
local function autopause() if G.st == 'play' then if G.role == 'guest' then G.emit('pau') else G.st = 'pause' end end end
function love.focus(f) if not f then autopause() end end
function love.visible(v) if not v then autopause() end end
local function held(a)
  for _, k in ipairs(bind[a]) do if love.keyboard.isDown(k) then return true end end
  for _, t in pairs(touches) do if t == a then return true end end
  for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then
    for _, b in ipairs(pads[a]) do if j:isGamepadDown(b) then return true end end
    local x, y = j:getGamepadAxis('leftx'), j:getGamepadAxis('lefty')
    if a == 'left' and x < -.4 or a == 'right' and x > .4 or a == 'down' and y > .55 then return true end
    if a == 'up' and y < -.55 then return true end
  end end
  return false
end
local function readInput()
  for _, a in ipairs(names) do local v = held(a); I[a..'P'] = (v and not I[a]) or pressed[a] or false; I[a] = v or pressed[a] or false end
  pressed = {}
  if tap then I.startP = true; tap = false end
end

---------------------------------------------------------------- partida guardada
-- partida3.txt: nivel, puntos, vidas, pescados, punto de control, pescados cogidos
-- progreso.txt: por nivel, medallas (1 pescados, 2 oro, 4 sin que te vean, 8 a tiempo), oro cogido y viñetas vistas
local P = {med={}, gold={}}
G.P = P
local function saveP() local o = {}; for i = 1, L.COUNT do local gd = 0; for k in pairs(P.gold[i] or {}) do gd = gd+2^(k-1) end o[i] = (P.med[i] or -1)..','..gd..','..(G.seen[i] and 1 or 0) end love.filesystem.write('progreso.txt', table.concat(o, ' ')) end
local function loadP()
  G.seen = {}; local s, i = love.filesystem.getInfo('progreso.txt') and love.filesystem.read('progreso.txt') or '', 0
  for a, b, c in s:gmatch('(-?%d+),(%d+),(%d)') do i = i+1; a, b = tonumber(a), tonumber(b); if a >= 0 then P.med[i] = a end; P.gold[i] = {}; for k = 1, 8 do if math.floor(b/2^(k-1))%2 == 1 then P.gold[i][k] = true end end; G.seen[i] = c == '1' end
  G.all = P.med[3] ~= nil
end
local function hasb(v, b) return math.floor(v/b)%2 == 1 end
function G.prog(n, med, gold)
  local old = P.med[n] or 0; local v = 0; for _, b in ipairs{1, 2, 4, 8} do if hasb(old, b) or hasb(med, b) then v = v+b end end
  P.med[n] = v; P.gold[n] = P.gold[n] or {}; for k in pairs(gold) do P.gold[n][k] = true end
  if n >= 3 then G.all = true end
  saveP()
end
function G.save(clear, nextLevel)
  if G.role == 'guest' then return end
  if G.seen then saveP() end
  if clear then love.filesystem.remove('partida3.txt') return end
  local got = {}
  if nextLevel then G.resume = false
  else for i in pairs(G.got) do got[#got+1] = i end end
  love.filesystem.write('partida3.txt', table.concat({nextLevel or L.n, G.score, G.lives, nextLevel and 0 or G.fish, nextLevel and 1 or G.cpi, table.concat(got, ',')}, '\n'))
end
local function load()
  local s = love.filesystem.getInfo('partida3.txt') and love.filesystem.read('partida3.txt')
  if not s then return end
  local n, a, b, c, d, rest = s:match('^(%d+)\n(%d+)\n(%d+)\n(%d+)\n(%d+)\n?(.*)$')
  if not n then return end
  n = math.max(1, math.min(tonumber(n), L.COUNT))
  L.load(n); G.sel = n
  G.score, G.lives, G.fish, G.cpi, G.resume = tonumber(a), math.max(1, tonumber(b)), tonumber(c), math.min(tonumber(d), #L.cps), true
  for i in rest:gmatch('%d+') do G.got[tonumber(i)] = true end
  for i = 1, G.cpi do G.lit[i] = true end
end

---------------------------------------------------------------- ventana y efectos
local function resize()
  local pw, ph = g.getPixelDimensions()
  portrait = ph > pw
  G.VW = math.floor(math.max(320, math.min(400, VH*pw/ph)))
  S = math.max(2, math.min(web and 3 or mobile and 5 or 6, math.min(pw/G.VW, ph/VH)))
  local w, h = math.floor(G.VW*S), math.floor(VH*S)
  scene = g.newCanvas(w, h, {dpiscale=1}); scene:setFilter('linear', 'linear')
  b1 = g.newCanvas(math.floor(w/5), math.floor(h/5), {dpiscale=1}); b2 = g.newCanvas(b1:getWidth(), b1:getHeight(), {dpiscale=1})
  local dw, dh = g.getDimensions()
  scaleOut = math.min(dw/w, dh/h)
  sx, sy = (dw-w*scaleOut)/2, portrait and math.min((dh-h*scaleOut)/2, dh*.14) or (dh-h*scaleOut)/2
  V.on = dh > dw*1.15
  local ax, ay, aw, ah = 0, 0, dw, dh
  if love.window.getSafeArea then ax, ay, aw, ah = love.window.getSafeArea() end
  V.k = math.min(aw/200, ah/340); V.x, V.y, V.H = ax+(aw-200*V.k)/2, ay, ah/V.k
  Scene.resize(G.VW, S); Scene.main = {scene, stencil=true}
  if G.pl then G.upCam(true) end
end
function love.resize() resize() end
function love.load()
  love.keyboard.setKeyRepeat(false)
  D, Scene, A = require 'dibujo', require 'scene', require 'actors'
  for _, s in ipairs{32, 64, 160} do fonts[s] = g.newFont('font/baloo2-bold.ttf', s); fonts[s]:setFilter('linear', 'linear') end
  Scene.init()
  blur = D.shader[[
    extern vec2 dir; extern float cut;
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      vec3 s = Texel(tex, tc).rgb*0.227;
      s += (Texel(tex, tc+dir*1.385).rgb+Texel(tex, tc-dir*1.385).rgb)*0.316;
      s += (Texel(tex, tc+dir*3.231).rgb+Texel(tex, tc-dir*3.231).rgb)*0.0703;
      return vec4(max(s-vec3(cut), 0.0)/(1.0-cut), 1.0);
    }]]
  final = D.shader[[
    extern Image bloom; extern float gy; extern float px; extern float time; extern float refl; extern vec3 grade; extern float hurt;
    float h2(vec2 p) { p = fract(p*vec2(123.34, 456.21)); p += dot(p, p+45.32); return fract(p.x*p.y); }
    float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h2(i), h2(i+vec2(1,0)), f.x), mix(h2(i+vec2(0,1)), h2(i+vec2(1,1)), f.x), f.y); }
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      vec3 c = Texel(tex, tc).rgb;
      float d = tc.y-gy;
      if (refl > 0.01 && d > 0.0) { // suelo mojado: charcos que reflejan la calle
        float pu = smoothstep(0.34, 0.62, ns(vec2((tc.x+px)*7.0, tc.y*34.0))*0.65+ns(vec2((tc.x+px)*23.0, tc.y*90.0))*0.35);
        float wob = sin((tc.x+px)*90.0+time*1.3)*0.0012+sin(tc.y*300.0+time*2.4)*0.0018;
        vec2 rc = vec2(tc.x+wob, gy-0.02-d*2.1);
        vec3 r = Texel(tex, rc).rgb*0.7+Texel(tex, rc+vec2(0.003, 0.006)).rgb*0.3+Texel(bloom, rc).rgb*0.9;
        c = c*(1.0-0.35*pu*refl)+r*refl*(0.30+0.85*pu)*(1.0-smoothstep(0.02, 0.24, d));
      }
      c += Texel(bloom, tc).rgb*0.55;
      vec2 v = tc-0.5; c *= 1.0-dot(v, v)*0.75;
      c = c*(1.0+c*0.12)/(1.0+c*c*0.16);
      float l = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(vec3(l), c, 1.12);
      c = mix(c*vec3(0.94, 0.98, 1.09), c*vec3(1.06, 1.0, 0.93), smoothstep(0.1, 0.6, l))*grade;
      c += (h2(tc*913.0+fract(time))-0.5)*0.022;
      c = mix(c, vec3(0.5, 0.03, 0.05), hurt*smoothstep(0.12, 0.5, dot(v, v)*1.6));
      return vec4(c, 1.0)*color;
    }]]
  Snd.load(); G.sfx = function(n, x) Snd.play(n, x and (x-G.cam.x-G.VW/2)/G.VW) end
  local function theme() TH = Scene.theme; Snd.theme(TH); A.resetScarf() end
  G.onLevel = function() Scene.co = G.co; G.gold = {}; for k in pairs(P.gold[L.n] or {}) do G.gold[k] = true end; for _, s in ipairs(L.spawns) do if s.t == 'gold' and G.gold[s.n] then G.got[s.id] = true end end; Scene.build(); theme(); G.banner = 220; G.shown = nil; Coop.onLevel() end
  loadP(); load(); resize(); Scene.build(); theme(); G.respawn()
  if love.filesystem.getInfo('dev.lua') then require 'dev' (G, readInput) end
end
local steps = 0
function love.update(dt)
  if G.auto then return end
  time = time+dt; acc = acc+math.min(.1, dt); steps = 0
  Snd.update(dt, G, I)
  if G.st ~= 'load' or G.role == 'guest' then Coop.update(dt) end
  if G.st == 'load' and G.role ~= 'guest' then
    if G.drawnLoad then -- ya se ha visto «Cargando»: ahora se construye el nivel
      G.drawnLoad = false
      if G.fresh then G.newGame(G.next) else G.loadLevel(G.next); G.st = 'play'; G.save() end
      G.enter(false)
      acc = 0
    end
    return
  end
  while acc >= 1/60 do readInput(); if I.muteP then Snd.mute() end G.step(); steps = steps+1; if G.banner and G.banner > 0 and G.st == 'play' then G.banner = G.banner-1 end acc = acc-1/60 end
  if (G.arena ~= nil) ~= (G.jefeOn or false) then G.jefeOn = G.arena ~= nil; Snd.boss(G.jefeOn, TH) end
  -- tormenta
  if TH.storm and G.st == 'play' then G.bolt = (G.bolt or 6)-dt; if G.bolt <= 0 then G.bolt = 7+math.random()*9; Scene.flash = 1; Snd.play('thunder') end end
  Scene.flash = math.max(0, (Scene.flash or 0)-dt*(Scene.flash > .5 and 3 or 1.2))
end

---------------------------------------------------------------- dibujo
local function txt(s, x, y, size, c, al, w)
  local f = size*S > 70 and 160 or size*S > 28 and 64 or 32
  local k = size/f; w = w or 400
  local ox = al == 'center' and x-w/2 or al == 'right' and x-w or x
  g.setFont(fonts[f])
  local ca = type(c) == 'table' and c[4] or 1
  D.col('#0c0818', .8*ca); for _, o in ipairs{{-1,0},{1,0},{0,-1},{0,1.6}} do g.printf(s, ox+o[1]*size*.055, y+o[2]*size*.055, w/k, al or 'left', 0, k) end
  D.col(c or '#ffffff'); g.printf(s, ox, y, w/k, al or 'left', 0, k)
end
local function world()
  local t, pl, W = time, G.pl, G.VW
  local X, Y = G.cam.x, G.cam.y
  if G.shake > 0 then X = X+math.sin(G.shake*2.6)*G.shake*.24; Y = Y+math.cos(G.shake*3.1)*G.shake*.14 end
  X = math.floor(X*S+.5)/S; Y = math.floor(Y*S+.5)/S
  local st = steps; steps = 0
  Scene.lightmap(X, Y, t, G)
  -- fondo
  g.setCanvas(Scene.main); g.clear(0, 0, 0, 1); g.push(); g.scale(S); Scene.drawBack(X, Y, t, G); g.pop()
  -- plano de juego, en su propio lienzo para iluminarlo
  g.setCanvas{Scene.P, stencil=true}; g.clear(0, 0, 0, 0); g.push(); g.scale(S); g.translate(-X, -Y)
  local function seen(e) return e.x > X-60 and e.x < X+W+60 end
  Scene.drawLevel(X, t, G, 0, 14)
  for _, e in ipairs(G.ents) do if e.t == 'nb' and seen(e) then A.vecina(e, t) end end
  Scene.drawLevel(X, t, G, 14, 99)
  for _, e in ipairs(G.ents) do if seen(e) then if e.t == 'fish' then A.fish(e.x, e.y, t) elseif e.t == 'milk' then A.milk(e.x, e.y, t) end end end
  for _, k in ipairs(G.crates) do if k.st ~= 'held' and seen(k) then if k.st == 'rest' then A.shadow(k.x+7, k.y+14.5, 13, .7) end A.crate(k.x, k.y-k.lift, k.rot) end end
  for _, e in ipairs(G.ents) do if (e.t == 'dog' or e.t == 'rat' or e.t == 'fly' or e.t == 'boss') and seen(e) then if e.t ~= 'fly' and not e.dead and e.ground then A.shadow(e.x+e.w/2, e.y+e.h+.5, e.w*.95, .75*(e.fade or 1)) end A.enemy(e, t) elseif e.t == 'pot' then A.pot(e.x+4, e.y+4, e.rot) end end
  for _, e in ipairs(G.ents) do if e.t == 'npc' and seen(e) then if e.go == nil or e.ground then A.shadow(e.x+5, e.y+e.h+.5, 15, .8) end; A.cat(e.x+5, e.y+e.h, e.dir, e.an or 'idle', e.at or 0, {t=t, scarf=st, wind=(TH.wind or 0), k='nube', id='npc'..e.id, cyc=e.an == 'run' and e.cyc or nil}) elseif e.t == 'gold' and seen(e) then A.gold(e.x, e.y, t)
    elseif e.t == 'thief' and seen(e) then g.setColor(1, 1, 1); D.frame('cuervo', e.go and 'fly' or 'perch', D.at('cuervo', e.go and 'fly' or 'perch', e.at or 0), e.x+6, e.y+14, 1.15, 1.15) end end
  if G.st ~= 'title' then for n = #G.pls, 1, -1 do local pl = G.pls[n]
    local K = pl.who == 2 and 'nube' or 'gato'
    if pl.ground and not pl.out then A.shadow(pl.x+5, pl.y+pl.h+.5, 15, .8) end
    if pl.carry and pl.an == 'pick' then local k = pl.carry; local f = math.max(0, k.ft or 0); A.crate(k.x+((k.fx or k.x)-k.x)*f, k.y-k.lift+((k.fy or k.y)-k.y)*f, 0) end
    local sq = pl.ground and (pl.land or 0) > 6 and .06 or (not pl.ground and pl.vy < -3.5) and -.05 or 0
    local wind = (TH.wind or 0)+(TH.rain or 0)*.3
    if G.st == 'dead' and not G.fell and not G.co then A.cat(pl.x+5, pl.y+pl.h, pl.face, 'hurt', 0, {t=t, scarf=st, wind=wind, k=K, r=(100-G.tmr)*.07*pl.face})
    elseif not (G.fell and not G.co) and not pl.out then
      A.cat(pl.x+5, pl.y+pl.h, pl.face, pl.an, pl.at, {cyc=(pl.an == 'run' or pl.an == 'walk' or pl.an == 'crun' or pl.an == 'crawl') and pl.cyc or nil, t=t, scarf=st, wind=wind, sq=sq, k=K, c=pl.inv > 0 and pl.acts ~= 'hurt' and not pl.down and G.st == 'play' and math.floor(G.frame/4)%2 == 1 and {1, 1, 1, .4} or nil, white=pl.acts == 'hurt' and pl.act > 11 and .7 or nil})
    end
    if pl.carry and pl.an ~= 'pick' then local k = pl.carry; A.crate(k.x+pl.face*.5, k.y-k.lift+(pl.an == 'crun' and math.sin((pl.cyc or 0)*12.6)*.6 or 0), 0) end
  end end
  for _, p in ipairs(G.parts) do A.part(p, false) end
  Scene.drawFrontWater(X, t)
  g.pop()
  -- se ilumina y se posa sobre el fondo
  g.setCanvas(Scene.main); g.setBlendMode('alpha', 'premultiplied'); local s = Scene.luz; g.setShader(s)
  s:send('lm', Scene.lm); local m = TH.moon; s:send('off', {(m and m[1] < .5 and -1 or 1)*.8/W, -.9/VH}); local r = D.hex(TH.rim); s:send('rim', {r[1], r[2], r[3]}); s:send('flash', Scene.flash or 0)
  g.setColor(1, 1, 1); g.draw(Scene.P); g.setShader(D.base); g.setBlendMode('alpha')
  -- lo que brilla
  g.push(); g.scale(S); g.translate(-X, -Y)
  Scene.drawEmit(X, Y, t, G); g.setBlendMode('add')
  for _, e in ipairs(G.ents) do if seen(e) then
    if e.t == 'fish' then D.glow('#50a8ff', e.x+6, e.y+4, 15, .28) elseif e.t == 'milk' then D.glow('#e0e8ff', e.x+3, e.y+5, 15, .22)
    elseif e.t == 'goal' then local b = math.sin(t*4)*2.4; D.glow('#ffc766', e.x+6, e.y-42+b, 16, .5); g.setColor(1, .88, .5); g.polygon('fill', e.x, e.y-46+b, e.x+12, e.y-46+b, e.x+6, e.y-38+b)
    elseif e.t == 'gold' then D.glow('#ffc030', e.x+6, e.y+4, 24, .42+.1*math.sin(t*4)); for i = 0, 2 do local q = t*1.4+i*2.1; D.glow('#fff0a0', e.x+6+math.cos(q)*11, e.y+4+math.sin(q*1.3)*8, 2.6, .5+.5*math.sin(t*6+i*2)) end
    elseif e.t == 'ember' then D.glow('#ff9030', e.x+6, e.y+6, 44, .5); Scene.fire(e.x+6, e.y+11, t); Scene.fire(e.x+6, e.y+11, t+.5)
    elseif e.t == 'thief' then local fx, fy = e.x+6+(e.go and 17 or 10), e.y+(e.go and 5 or 2); D.glow('#ff9030', fx, fy, 34, .5); Scene.fire(fx, fy+4, t)
    elseif (e.t == 'dog' or e.t == 'rat' or e.t == 'fly' or e.t == 'boss') and not e.dead and e.s ~= 'flee' then
      if e.stun > 0 and (e.t == 'dog' or e.t == 'boss') then for i = 0, 2 do D.glow('#ffe27a', e.x+e.w/2+e.dir*6+math.cos(t*6+i*2.1)*8, e.y-11+math.sin(t*6+i*2.1)*2.4, 4, .9) end end
      if e.s == 'warn' or e.s == 'guard' or e.s == 'crouch' then D.glow('#ff4030', e.x+e.w/2+e.dir*e.w*.5, e.y+2, e.t == 'boss' and 22 or 11, .32+.22*math.sin(t*26)) end
    end
  end end
  for _, p in ipairs(G.parts) do A.part(p, true) end
  for _, pl in ipairs(G.pls) do if pl.acts == 'swipe' and pl.act <= 13 and pl.act >= 3 then -- estela del zarpazo
    local k = (13-pl.act)/10; local cx, cy = pl.x+5+pl.face*7, pl.y+5; g.setLineWidth(1.5*(1-k)+.3)
    for i = -1, 1 do g.setColor(1, .95, .8, (1-k)*.9); local a0 = -1.25+k*1.5; g.arc('line', 'open', cx, cy, 13+i*3.2, pl.face > 0 and a0 or math.pi-a0, pl.face > 0 and a0+1.15 or math.pi-a0-1.15, 12) end
  elseif pl.acts == 'pounce' or pl.acts == 'slide' then for i = 1, 4 do g.setColor(1, .9, .75, .18*(1-i/5)); g.setLineWidth(1); local y = pl.y+3+i*3.4; g.line(pl.x+5-pl.face*(8+i*2), y, pl.x+5-pl.face*(24+i*5), y) end
  elseif pl.acts == 'pound' and pl.act <= 34 then for i = -1, 1 do g.setColor(1, .9, .75, .28); g.setLineWidth(1); g.line(pl.x+5+i*5, pl.y-6, pl.x+5+i*5, pl.y-28) end end end
  if G.slam then local k = G.slam.t/18; g.setColor(1, .92, .75, (1-k)*.6); g.setLineWidth(2*(1-k)+.4); g.ellipse('line', G.slam.x, G.slam.y, 8+k*42, 2+k*7) end
  g.setBlendMode('alpha')
  for _, e in ipairs(G.ents) do if e.mark and seen(e) then local k = math.min(1, (40-e.markT)/5); txt(e.mark, e.x+e.w/2, e.y-14-14*k, 15, e.mark == '!' and '#ff6a4a' or '#ffe27a', 'center') end end
  -- compañero caído: anillo que se llena mientras lo levantan
  for _, p in ipairs(G.pls) do if p.down and not p.out then local x, y = p.x+5, p.y-10; g.setLineWidth(2); g.setColor(.05, .04, .15, .8); g.circle('line', x, y, 7, 32); g.setColor(1, .85, .4); g.arc('line', 'open', x, y, 7, -math.pi/2, -math.pi/2+math.pi*2*math.min(1, (p.rev or 0)/55), 32); A.heart(x, y, .5, math.sin(t*6) > -.3) end end
  for _, p in ipairs(G.pops) do txt(p.t, p.x, p.y-4, 9, D.hex('#ffe27a', math.min(1, p.l/15)), 'center') end
  g.pop()
  g.push(); g.scale(S); Scene.drawFront(X, Y, t); g.pop()
  G.sX, G.sY = X, Y
  return X, Y
end
local medals
local function veil(a) g.setColor(.04, .03, .14, a); g.rectangle('fill', 0, 0, G.VW, VH) end
local function hud(k)
  local W, t, pl = G.VW, time, G.pl
  -- la Consola pone su botón de salir (casa) en la esquina superior izquierda: el marcador empieza a su derecha
  local sl = love.window.getSafeArea and love.window.getSafeArea() or 0
  local m = math.max(0, (sl+58-sx)/k)
  for i = 0, 3 do A.heart(m+13+i*13, 13, 1.12, i < pl.hp) end
  g.push(); g.translate(m+75, 22); g.scale(.55); A.cat(0, 0, 1, 'idle', 0, {k=pl.who == 2 and 'nube' or 'gato'}); g.pop(); txt('×'..math.max(G.lives, 0), m+84, 5.5, 11)
  local mate = G.mate()
  if mate then -- vida del compañero y flecha hacia él si no se le ve
    for i = 0, 3 do A.heart(m+9+i*8, 28, .62, i < mate.hp) end; txt(mate.who == 2 and 'Nube' or 'Bigotes', m+42, 23.5, 7.5, '#cfd2ff')
    local mx, my = mate.x+5-(G.sX or 0), mate.y-(G.sY or 0)
    if mx < 0 or mx > W or my < -10 or my > VH then
      local ax, ay = math.max(14, math.min(W-14, mx)), math.max(44, math.min(VH-40, my)); local q = math.atan2(my-ay, mx-ax)
      g.push(); g.translate(ax, ay); D.col('#140c2c', .8); g.circle('fill', 0, 0, 9, 24); D.col(mate.down and '#ff6a4a' or '#ffe27a'); g.rotate(q); g.polygon('fill', 7, 0, -4, -5, -4, 5); g.pop()
    end
  end
  for _, e in ipairs(G.ents) do if e.t == 'boss' and G.arena and e.s ~= 'wait' then -- vida del jefe
    local w = 150; local x = W/2-w/2; txt('El Mastín', W/2, 26, 9, '#ffd8a0', 'center'); g.setColor(.06, .04, .12, .85); g.rectangle('fill', x-1.5, 38.5, w+3, 7, 3); g.setColor(.86, .2, .2); g.rectangle('fill', x, 40, w*math.max(0, e.hp)/8, 4, 2); g.setColor(1, 1, 1, .35); g.rectangle('fill', x, 40, w*math.max(0, e.hp)/8, 1.3, 1)
  end end
  A.fish(m+107, 9, .15); txt(G.fish..'/'..L.fishTotal, m+124, 5.5, 11)
  if L.golds > 0 then local c = 0; for _ in pairs(G.gold) do c = c+1 end; for i = 1, L.golds do g.setColor(1, 1, 1, i <= c and 1 or .22); if D.data.anim.pezoro then D.frame('pezoro', 'spin', 1, m+158+i*15, 19.5, .85, .85) end end end
  txt(tostring(G.score), W-9-((showPad and not portrait) and math.max(34, (g.getWidth()-(sx+W*k))/k+58) or 0), 5.5, 11, '#ffffff', 'right')
end
local MED = {{1, 'Pescados'}, {2, 'Oro'}, {4, 'Sin que te vean'}, {8, 'A tiempo'}}
function medals(x, y, v, gold, k, names)
  local l = {}; for _, q in ipairs(MED) do if q[1] ~= 2 or gold then l[#l+1] = q end end
  for i, q in ipairs(l) do local px = x+(i-(#l+1)/2)*(names and 74 or 20)*k; local on = v and hasb(v, q[1])
    if on then D.col('#c8801c') else g.setColor(.12, .1, .24, .8) end g.circle('fill', px, y, 7*k, 28); if on then D.col('#ffd060') else g.setColor(.3, .28, .46, .8) end g.circle('fill', px, y, 5.6*k, 28)
    if on then D.col('#8a5010') else g.setColor(.14, .12, .26) end; g.push(); g.translate(px, y); g.scale(k)
    if q[1] == 1 then g.ellipse('fill', -.6, 0, 2.7, 1.5); g.polygon('fill', 1.6, 0, 3.6, -1.6, 3.6, 1.6) elseif q[1] == 2 then g.polygon('fill', 0, -3.3, 1, -1, 3.3, -1, 1.5, .6, 2.1, 3, 0, 1.6); g.polygon('fill', 0, -3.3, -1, -1, -3.3, -1, -1.5, .6, -2.1, 3, 0, 1.6)
    elseif q[1] == 4 then g.setLineWidth(.9); g.ellipse('line', 0, 0, 3.2, 1.8); g.circle('fill', 0, 0, 1); g.line(-2.8, 2.6, 2.8, -2.6) else g.setLineWidth(.9); g.circle('line', 0, 0, 2.9, 20); g.line(0, 0, 0, -1.9); g.line(0, 0, 1.4, .8) end
    g.pop(); if names then txt(q[2], px, y+8*k, 8, on and '#ffe27a' or '#8c88b0', 'center') end
  end
end
local function cats(x, y, k, an, d) -- Bigotes y, si hay dos consolas, Nube a su lado
  g.push(); g.translate(x, y); g.scale(k); d = G.co and d or 0
  A.shadow(-d, 0, 15, .8); A.cat(-d, 0, 1, an or (math.floor(time/9)%2 == 0 and 'idle' or 'look'), math.floor(an and time*60 or time%9*60), {t=time, scarf=1, wind=.8})
  if G.co then A.shadow(d, 0, 15, .8); A.cat(d, 0, an and 1 or -1, an or 'idle', math.floor(time*60)+40, {k='nube', id='tn', t=time, scarf=1, wind=.8}) end
  g.pop()
end
local function ayudas()
  local z = showPad and 'Zarpa' or 'X'
  return {{z, 'zarpazo, o coger y lanzar cajas'}, {'En el aire, '..z, G.skill.dash and 'embestida' or 'zarpazo'}, {'En el aire, abajo + '..z, G.skill.pound and 'panzazo' or '???'}, {'Corriendo, abajo', 'deslizarse'}, {'Contra un muro, saltar', 'rebotar en la pared'}, {'Hacia un borde', 'agarrarse y subir'}, G.co and {'Agáchate', 'y tu compañero rebotará en tu espalda'} or {'Abajo, quieto', 'agacharse: cuesta más verte'}}
end
local function consejo() -- primeras lecciones del nivel 1
  local z, x = showPad and 'Zarpa' or 'X', G.pl.x/TS
  if x < 8 then return showPad and 'Muévete a la izquierda y salta a la derecha' or 'Flechas para moverte, espacio para saltar'
  elseif x > 9 and x < 17 then return z..' junto a una caja la coge; otra vez la lanza'
  elseif x > 23.5 and x < 34 then return 'Arriba y abajo para usar las escaleras'
  elseif x > 38 and x < 50 then return '¡Un perro! '..z..' da un zarpazo'
  elseif x > 56 and x < 64 then return 'Salta hacia un borde para agarrarte y subir' end
end
local function tiempos() local s = math.floor(G.run.t/60); return string.format('%d:%02d (objetivo %d:%02d)', math.floor(s/60), s%60, math.floor(G.par()/60), G.par()%60) end
-- menús y avisos con el aparato de pie (lienzo V)
function V.overlay()
  local H, t, c, st = V.H, time, 100, G.st
  local go = showPad and 'Toca' or 'Pulsa Intro o A'
  local on = math.sin(t*4) > -.4
  local dw, dh = g.getDimensions()
  local function velo(a) g.setColor(.04, .03, .14, a); g.rectangle('fill', -V.x/V.k, -V.y/V.k, dw/V.k, dh/V.k) end
  if st == 'story' and G.story and Hist.vin[G.story.key] then
    local y = G.story; local p = Hist.vin[y.key][y.i] or Hist.vin[y.key][1]; local im = D.img('v_'..p[1]); local iw, ih = im:getDimensions()
    local a = math.min(1, y.t/18); local ww, hh, top = dw/V.k, 150, H*.14; local k = math.max(ww/iw, hh/ih)*(1.02+math.min(.07, y.t*.00012))
    velo(1); g.setColor(a, a, a); g.setScissor(0, V.y+top*V.k, dw, hh*V.k); g.draw(im, c, top+hh*.47, 0, k, k, iw/2, ih*.47); g.setScissor()
    g.setColor(1, .72, .33, .9); g.rectangle('fill', c-ww/2, top-1, ww, 1); g.rectangle('fill', c-ww/2, top+hh, ww, 1)
    local n = #p[2]; local u = math.min(n, math.floor(y.t*1.3)); while u < n and u > 0 do local b = p[2]:byte(u+1); if b and b >= 128 and b < 192 then u = u+1 else break end end
    txt(p[2]:sub(1, u), c, top+hh+10, 12.5, '#fff0d8', 'center', 184); if u >= n and on then txt(go, c, H-34, 15, '#ffe27a', 'center') end
  elseif st == 'title' then
    velo(.5); g.setBlendMode('add'); D.glow('#ffb04e', c, H-150, 130, .3, 60); g.setBlendMode('alpha')
    if G.role == 'guest' then
      txt('Bigotes y Nube', c, 34, 25, '#ffb054', 'center'); cats(c, H-140, 2.4, nil, 16)
      txt('Tú llevas a Nube', c, H-122, 18, '#fff0d8', 'center'); txt('En la otra consola están eligiendo nivel…', c, H-84, 12.5, '#cfd2ff', 'center', 170) return
    end
    txt('Bigotes', c, 22, 46, '#ffb054', 'center')
    local cont = G.resume and G.sel == L.n; local cn, ct = Hist.cap(G.sel)
    txt('Capítulo '..cn..': '..ct, c, 94, 10.5, '#cfd2ff', 'center', 196); txt('Nivel '..G.sel, c, 110, 13, '#ffe27a', 'center'); txt(L.names[G.sel], c, 128, 15, '#fff0d8', 'center', 136)
    for _, s in ipairs{-1, 1} do local ax = c+s*84; D.col('#140c2c', .85); g.circle('fill', ax, 138, 14, 32); D.col('#ffe27a'); g.polygon('fill', ax+s*8, 138, ax-s*5, 129.5, ax-s*5, 146.5) end
    cats(c, H-104, 2.6, nil, 16)
    local md = P.med[G.sel]; if (md or 0) > 0 then medals(c, H-88, md, G.sel <= 3, 1.1) end
    if on then txt(go..(cont and not G.co and ' para continuar' or ' para jugar')..(G.co and ' los dos' or ''), c, H-76, showPad and 18 or 14, '#ffe27a', 'center') end
    txt(G.co and 'Conectado con '..(Coop.name() or 'la otra consola')..': tú llevas a Bigotes' or 'Para jugar a dobles, conecta otra consola desde los cartuchos', c, H-44, 10.5, '#cfd2ff', 'center', 180)
  elseif st == 'load' then velo(.75); txt('Cargando…', c, H*.42, 26, '#fff0d8', 'center'); G.drawnLoad = true
  elseif st == 'clear' then
    velo(.55); txt('¡Nivel superado!', c, 34, 23, '#ffb054', 'center'); txt(L.name, c, 74, 14, '#fff0d8', 'center', 180)
    txt('Pescados: '..G.fish..' de '..L.fishTotal, c, 116, 13, '#fff0d8', 'center'); txt('Tiempo: '..tiempos(), c, 136, 13, '#fff0d8', 'center')
    medals(c, 174, G.med, G.hasGold, G.hasGold and .68 or .84, true); cats(c, H-74, 2.1, 'win', 15)
    if on and G.tmr <= 0 then txt(go..' para seguir:\n'..L.names[L.n+1], c, H-62, 14, '#ffe27a', 'center', 190) end
  elseif st == 'pause' then
    velo(.68); txt('Pausa', c, 16, 36, '#ffb054', 'center'); txt(go..' para seguir', c, 70, 15, '#ffe27a', 'center')
    local l = ayudas(); local h = math.min(36, (H-104)/#l)
    for i, q in ipairs(l) do local y = 98+(i-1)*h; txt(q[1], c, y, 10.5, '#ffe27a', 'center', 196); txt(q[2], c, y+13, 10.5, '#fff0d8', 'center', 198) end
  elseif st == 'over' then velo(.68); txt('Fin de la partida', c, H*.25, 23, '#ffb054', 'center'); txt('Puntos: '..G.score, c, H*.25+46, 18, '#fff0d8', 'center'); if on then txt(go..' para seguir desde la última farola', c, H*.25+88, 15, '#ffe27a', 'center', 170) end
  elseif st == 'win' then
    velo(.55); txt('¡Bigotes llegó a casa!', c, 34, 24, '#ffb054', 'center', 180); txt('Puntos: '..G.score, c, 118, 18, '#fff0d8', 'center'); txt('Pescados: '..G.fish..' de '..L.fishTotal, c, 146, 15, '#fff0d8', 'center')
    cats(c, H-80, 2.8, 'win', 16); if on then txt(go..' para jugar otra vez', c, H-62, showPad and 16 or 13, '#ffe27a', 'center') end
  elseif st == 'play' then -- los avisos, debajo de la escena
    local y = (sy+VH*S*scaleOut-V.y)/V.k+6
    if G.pl.won then txt(G.role == 'guest' and 'Espera a Bigotes…' or 'Espera a Nube…', c, y, 16, '#ffe27a', 'center')
    elseif G.co and G.pl.down then txt('¡Te han tumbado! Que se quede a tu lado para levantarte', c, y, 12, '#ffe27a', 'center', 184)
    elseif (G.banner or 0) > 0 then
      local a = math.min(1, G.banner/30, (200-G.banner)/20); local cn, ct = Hist.cap(L.n)
      txt('Capítulo '..cn..' · '..ct, c, y, 10.5, D.hex('#cfd2ff', a), 'center', 196); txt(L.name, c, y+15, 15, D.hex('#ffe9c0', a), 'center', 190)
    elseif L.n == 1 and G.pl.x/TS < 70 and not G.bub then local s = consejo(); if s then txt(s, c, y, 12, '#fff0d8', 'center', 180) end end
  end
end
local function overlay()
  local W, t, c = G.VW, time, G.VW/2
  local go = showPad and 'Toca' or 'Pulsa Intro o A'
  local on = math.sin(t*4) > -.4
  if G.st == 'story' and G.story and Hist.vin[G.story.key] then
    local y = G.story; local p = Hist.vin[y.key][y.i] or Hist.vin[y.key][1]; local im = D.img('v_'..p[1]); local iw, ih = im:getDimensions()
    local a = math.min(1, y.t/18); local z = 1.04+math.min(.07, y.t*.00012); local k = math.max(W/iw, VH/ih)*z
    g.setColor(0, 0, 0); g.rectangle('fill', 0, 0, W, VH); g.setColor(a, a, a); g.setScissor(sx, sy, W*S*scaleOut, VH*S*scaleOut); g.draw(im, W/2, VH*.44, 0, k, k, iw/2, ih*.45); g.setScissor()
    g.setColor(.03, .02, .08, .84); g.rectangle('fill', 0, VH-48, W, 48); g.setColor(1, .72, .33, .9); g.rectangle('fill', 0, VH-48.6, W, .8)
    local n = #p[2]; local u = math.min(n, math.floor(y.t*1.3)); while u < n and u > 0 do local b = p[2]:byte(u+1); if b and b >= 128 and b < 192 then u = u+1 else break end end
    txt(p[2]:sub(1, u), c, VH-44, 10.5, '#fff0d8', 'center', math.min(W-70, 330)); if u >= n and on then txt(go, W-8, VH-13, 7.5, '#ffe27a', 'right') end
  elseif G.st == 'title' and G.role == 'guest' then
    veil(.6); txt('Bigotes y Nube', c, 6, 30, '#ffb054', 'center'); g.push(); g.translate(c, 122); g.scale(1.5); A.shadow(-14, 0, 15, .8); A.shadow(14, 0, 15, .8); A.cat(-14, 0, 1, 'idle', math.floor(t*60)); A.cat(14, 0, -1, 'idle', math.floor(t*60)+40, {k='nube', id='tn', t=t, scarf=1, wind=.8}); g.pop()
    txt('Tú llevas a Nube', c, 128, 14, '#fff0d8', 'center'); txt('En la otra consola están eligiendo nivel…', c, 148, 10, '#cfd2ff', 'center', 340)
  elseif G.st == 'title' then
    veil(.5); g.setBlendMode('add'); D.glow('#ffb04e', c, 100, 120, .3, 60); g.setBlendMode('alpha')
    txt('Bigotes', c, -6, 40, '#ffb054', 'center')
    local cont = G.resume and G.sel == L.n
    local cn, ct = Hist.cap(G.sel); txt('Capítulo '..cn..': '..ct..'  ·  Nivel '..G.sel, c, 45, 8.5, '#cfd2ff', 'center'); txt(L.names[G.sel], c, 54, 13, '#fff0d8', 'center', 300)
    for _, s in ipairs{-1, 1} do local ax = c+s*(W*.5-22); D.col('#140c2c', .85); g.polygon('fill', ax+s*9, 62, ax-s*5, 52.5, ax-s*5, 71.5); D.col('#ffe27a'); g.polygon('fill', ax+s*7, 62, ax-s*4, 54.5, ax-s*4, 69.5) end
    g.push(); g.translate(c, 127); g.scale(1.5); A.shadow(0, 0, 15, .8); A.cat(0, 0, 1, math.floor(t/9)%2 == 0 and 'idle' or 'look', math.floor(t%9*60), {t=t, scarf=1, wind=.8}); g.pop()
    if G.co then g.push(); g.translate(c+34, 127); g.scale(1.5); A.shadow(0, 0, 15, .8); A.cat(0, 0, -1, 'idle', math.floor(t*60)+40, {k='nube', id='tn', t=t, scarf=1, wind=.8}); g.pop() end
    local md = P.med[G.sel]; if (md or 0) > 0 then medals(c, 76, md, G.sel <= 3, .72) end
    if on then txt(go..(cont and not G.co and ' para continuar' or ' para jugar')..(G.co and ' los dos' or ''), c, 132, 13, '#ffe27a', 'center') end
    txt(G.co and 'Conectado con '..(Coop.name() or 'la otra consola')..': tú llevas a Bigotes' or 'Para jugar a dobles, conecta otra consola desde los cartuchos', c, 153, 9, '#cfd2ff', 'center', 360)
  elseif G.st == 'load' then veil(.75); txt('Cargando…', c, 70, 22, '#fff0d8', 'center'); G.drawnLoad = true
  elseif G.st == 'clear' then
    veil(.5); txt('¡Nivel superado!', c, 6, 24, '#ffb054', 'center'); txt(L.name, c, 36, 11, '#fff0d8', 'center', 300)
    txt('Pescados: '..G.fish..' de '..L.fishTotal..'   Tiempo: '..tiempos(), c, 50, 9, '#fff0d8', 'center', 360); medals(c, 72, G.med, G.hasGold, 1, true)
    g.push(); g.translate(c, 142); g.scale(1.25); local d = G.co and 14 or 0; A.shadow(-d, 0, 15, .8); A.cat(-d, 0, 1, 'win', math.floor(t*60)); if G.co then A.shadow(d, 0, 15, .8); A.cat(d, 0, 1, 'win', math.floor(t*60)+22, {k='nube'}) end g.pop()
    if on and G.tmr <= 0 then txt(go..' para seguir: '..L.names[L.n+1], c, 150, 11, '#ffe27a', 'center', 320) end
  elseif G.st == 'play' and G.pl.won then txt(G.role == 'guest' and 'Espera a Bigotes…' or 'Espera a Nube…', c, 40, 14, '#ffe27a', 'center')
  elseif G.st == 'play' and G.co and G.pl.down then txt('¡Te han tumbado! Que se quede a tu lado para levantarte', c, 150, 11, '#ffe27a', 'center', 360)
  elseif G.st == 'play' and L.n == 1 and (G.banner or 0) <= 0 and G.pl.x/TS < 70 and not G.bub then
    local s = consejo()
    if s then txt(s, c, 160, 10, '#fff0d8', 'center', 330) end
  elseif G.st == 'play' and G.banner and G.banner > 0 then
    local a = math.min(1, G.banner/30, (200-G.banner)/20)
    local cn, ct = Hist.cap(L.n); txt('Capítulo '..cn..' · '..ct, c, 30, 11, D.hex('#cfd2ff', a), 'center', 320); txt(L.name, c, 42, 18, D.hex('#ffe9c0', a), 'center', 320)
  elseif G.st == 'pause' then veil(.62); txt('Pausa', c, 14, 28, '#ffb054', 'center'); txt(go..' para seguir', c, 48, 11, '#fff0d8', 'center')
    for i, l in ipairs(ayudas()) do
      txt(l[1], c-6, 62+i*13, 8.5, '#ffe27a', 'right', 200); txt(l[2], c+2, 62+i*13, 8.5, '#fff0d8', 'left', 220) end
  elseif G.st == 'over' then veil(.65); txt('Fin de la partida', c, 46, 26, '#ffb054', 'center'); txt('Puntos: '..G.score, c, 84, 14, '#fff0d8', 'center'); if on then txt(go..' para seguir desde la última farola', c, 112, 12, '#ffe27a', 'center') end
  elseif G.st == 'win' then
    veil(.5); txt('¡Bigotes llegó a casa!', c, 20, 25, '#ffb054', 'center'); txt('Puntos: '..G.score, c, 54, 14, '#fff0d8', 'center'); txt('Pescados: '..G.fish..' de '..L.fishTotal, c, 72, 12, '#fff0d8', 'center')
    g.push(); g.translate(c, 134); g.scale(2.2); A.shadow(0, 0, 15, .8); A.cat(0, 0, 1, 'win', math.floor(t*60)); g.pop()
    if on then txt(go..' para jugar otra vez', c, 146, 12, '#ffe27a', 'center') end
  end
end
local function pad()
  if not showPad or G.st ~= 'play' then return end
  for _, b in ipairs(buttons()) do
    local on = false; for _, t in pairs(touches) do if t == b.a then on = true end end
    g.setColor(.12, .1, .3, on and .75 or .42); g.circle('fill', b.x, b.y, b.r, 48)
    g.setColor(1, .9, .75, on and 1 or .6); g.setLineWidth(math.max(1.5, b.r*.05)); g.circle('line', b.x, b.y, b.r, 48)
    if b.a == 'pause' then local q = b.r*.34; g.rectangle('fill', b.x-q, b.y-q, q*.66, q*2, q*.15); g.rectangle('fill', b.x+q*.34, b.y-q, q*.66, q*2, q*.15)
    elseif b.txt then local f = fonts[32]; local k = b.r*.46/32; g.setFont(f); g.print(b.txt, b.x, b.y, 0, k, k, f:getWidth(b.txt)/2, f:getHeight()/2)
    else local q = b.r*.42; g.push(); g.translate(b.x, b.y); g.rotate(b.d); g.polygon('fill', q, 0, -q*.7, -q, -q*.7, q); g.pop() end
  end
end
function love.draw()
  if G.auto then time = G.frame/60; steps = G.dsteps or 1 end
  g.setLineStyle('smooth'); g.setLineJoin('bevel'); g.setShader(D.base)
  local X, Y = world()
  g.setCanvas()
  local bw, bh, sw, shh = b1:getWidth(), b1:getHeight(), scene:getWidth(), scene:getHeight()
  g.setColor(1, 1, 1); g.setBlendMode('replace', 'premultiplied')
  g.setShader(blur); blur:send('cut', .52); blur:send('dir', {1.6/bw, 0}); g.setCanvas(b1); g.draw(scene, 0, 0, 0, bw/sw, bh/shh)
  blur:send('cut', 0); blur:send('dir', {0, 1.6/bh}); g.setCanvas(b2); g.draw(b1)
  blur:send('dir', {2.6/bw, 0}); g.setCanvas(b1); g.draw(b2); blur:send('dir', {0, 2.6/bh}); g.setCanvas(b2); g.draw(b1)
  g.setCanvas(); g.setShader(final)
  final:send('bloom', b2); final:send('gy', (GYP+6-Y)/VH); final:send('px', X/G.VW); final:send('time', time%600); final:send('refl', TH.refl or 0); final:send('grade', TH.grade or {1, 1, 1}); final:send('hurt', G.pl.hp == 1 and G.st == 'play' and .35+.2*math.sin(time*5) or G.pl.acts == 'hurt' and .32 or 0)
  local menu = V.on and G.st ~= 'play' and G.st ~= 'dead'
  if menu then local dw, dh = g.getDimensions(); local z = math.max(dw/sw, dh/shh); g.draw(scene, dw/2, dh/2, 0, z, z, sw/2, shh/2) -- de fondo, la escena llena la pantalla
  else g.draw(scene, sx, sy, 0, scaleOut) end
  g.setShader(D.base); g.setBlendMode('alpha')
  local k = scaleOut*S
  g.push(); g.translate(sx, sy); g.scale(k)
  if G.bub and G.st == 'play' then
    local b = G.bub; local who; local bx, by = b.x or G.pl.x, b.y or G.pl.y
    if b.who == 'B' or b.who == 'N' then for _, p in ipairs(G.pls) do if (p.who == 2) == (b.who == 'N') then who = p end end; if b.who == 'B' and not who then who = G.pl end; if b.who == 'N' and b.e and not b.e.gone then who = b.e end
      if who then bx, by = who.x+5, who.y-14 end
    elseif b.who == 'D' then for _, e in ipairs(G.ents) do if e.t == 'boss' then bx, by = e.x+20, e.y-26 end end
    elseif b.who == 'V' then for _, e in ipairs(G.ents) do if e.t == 'nb' and math.abs(e.x-b.x) < 120 then bx, by = e.x+7, e.y-2 end end end
    local f = fonts[32]; local q = (V.on and 12 or 9)/32; local w0 = math.min(V.on and 200 or 150, f:getWidth(b.text)*q); local _, l = f:getWrap(b.text, w0/q+1); local lh = f:getHeight()*f:getLineHeight()*q; local h = #l*lh+5; local w = w0+14
    local a = math.min(1, b.t/12, (b.m-b.t)/8); local px, py = bx-(G.sX or 0), by-(G.sY or 0); local x = math.max(6, math.min(G.VW-w-6, px-w*.42)); local y = math.max(30, math.min(VH-h-60, py-h-6))
    g.setColor(.08, .05, .16, .85*a); g.rectangle('fill', x-1, y-1, w+2, h+2, 7); g.setColor(1, .97, .9, a); g.rectangle('fill', x, y, w, h, 6); local tx = math.max(x+9, math.min(x+w-9, px)); if py > y+h then g.polygon('fill', tx-4, y+h-.5, tx+4, y+h-.5, math.max(x, math.min(x+w, px)), math.min(py, y+h+9)) end
    g.setFont(f); g.setColor(.13, .08, .2, a); g.printf(b.text, x+7, y+2.6, w0/q+2, 'center', 0, q)
  end
  if G.st ~= 'title' and G.st ~= 'story' and not menu then hud(k) end
  if V.on then g.pop(); g.push(); g.translate(V.x, V.y); g.scale(V.k); V.overlay() else overlay() end
  g.pop(); pad()
end
