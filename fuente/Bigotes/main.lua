-- Bigotes: noche en el barrio · versión HD para LÖVE 11
io.stdout:setvbuf('no')
if os.getenv('DEV') then love.errorhandler = function(m) print('ERR', m, debug.traceback()) return function() return 1 end end end
local L, G, Snd = require 'level', require 'game', require 'sound'
local D, Scene, A
local g = love.graphics
local I, TS, GYP = G.I, L.TS, L.GY*L.TS
local TH -- tema del nivel actual (de scene.lua)
local VH = 180
local web = love.system.getOS() == 'Web'
local mobile = love.system.getOS() == 'iOS' or love.system.getOS() == 'Android' or os.getenv('MOB') ~= nil
local fonts, scene, b1, b2, blur, final = {}, nil, nil, nil, nil, nil
local S, sx, sy, scaleOut, acc, time, portrait = 4, 0, 0, 1, 0, 0, false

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
    {a='jump', x=rx-r*1.35, y=b-r*1.35, r=r*1.35, txt='Saltar'}, {a='act', x=rx-r*ax, y=b-r*ay, r=r*1.15, txt=G.pl and G.pl.carry and 'Lanzar' or 'Coger'},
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
function love.focus(f) if not f and G.st == 'play' then G.st = 'pause' end end
function love.visible(v) if not v and G.st == 'play' then G.st = 'pause' end end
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
-- partida2.txt: nivel, puntos, vidas, pescados, punto de control, pescados cogidos
function G.save(clear, nextLevel)
  if clear then love.filesystem.remove('partida2.txt') return end
  local got = {}
  if nextLevel then G.resume = false
  else for i in pairs(G.got) do got[#got+1] = i end end
  love.filesystem.write('partida2.txt', table.concat({nextLevel or L.n, G.score, G.lives, nextLevel and 0 or G.fish, nextLevel and 1 or G.cpi, table.concat(got, ',')}, '\n'))
end
local function load()
  local s = love.filesystem.getInfo('partida2.txt') and love.filesystem.read('partida2.txt')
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
local msaa = 0
local function resize()
  local pw, ph = g.getPixelDimensions()
  portrait = ph > pw
  G.VW = math.floor(math.max(320, math.min(400, VH*pw/ph)))
  S = math.max(2, math.min(web and 3 or mobile and 5 or 8, math.min(pw/G.VW, ph/VH)))
  local w, h = math.floor(G.VW*S), math.floor(VH*S)
  scene = g.newCanvas(w, h, {dpiscale=1, msaa=msaa}); scene:setFilter('linear', 'linear')
  b1 = g.newCanvas(math.floor(w/5), math.floor(h/5), {dpiscale=1}); b2 = g.newCanvas(b1:getWidth(), b1:getHeight(), {dpiscale=1})
  local dw, dh = g.getDimensions()
  scaleOut = math.min(dw/w, dh/h)
  sx, sy = (dw-w*scaleOut)/2, portrait and math.min((dh-h*scaleOut)/2, dh*.14) or (dh-h*scaleOut)/2
  if G.pl then G.upCam(true) end
end
function love.resize() resize() end
function love.load()
  love.keyboard.setKeyRepeat(false)
  msaa = math.min(4, g.getSystemLimits().canvasmsaa or 0)
  D, Scene, A = require 'draw', require 'scene', require 'actors'
  for _, s in ipairs{32, 64, 160} do fonts[s] = g.newFont('font/baloo2-bold.ttf', s); fonts[s]:setFilter('linear', 'linear') end
  blur = g.newShader[[
    extern vec2 dir; extern float cut;
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      vec3 s = Texel(tex, tc).rgb*0.227;
      s += (Texel(tex, tc+dir*1.385).rgb+Texel(tex, tc-dir*1.385).rgb)*0.316;
      s += (Texel(tex, tc+dir*3.231).rgb+Texel(tex, tc-dir*3.231).rgb)*0.0703;
      return vec4(max(s-vec3(cut), 0.0)/(1.0-cut), 1.0);
    }]]
  final = g.newShader[[
    extern Image bloom; extern float gy; extern float px; extern float time; extern float refl;
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      vec3 c = Texel(tex, tc).rgb;
      float d = tc.y-gy;
      if (d > 0.0) { // suelo mojado: refleja la calle
        float wob = sin((tc.x+px)*90.0+time*1.3)*0.0016+sin(tc.y*260.0+time*2.1)*0.0022;
        vec2 rc = vec2(tc.x+wob, gy-0.055-d*1.9);
        vec3 r = Texel(tex, rc).rgb+Texel(bloom, rc).rgb*0.8;
        c += r*refl*(1.0-smoothstep(0.0, 0.19, d));
      }
      c += Texel(bloom, tc).rgb*0.42;
      vec2 v = tc-0.5; c *= 1.0-dot(v, v)*0.5;
      return vec4(c, 1.0)*color;
    }]]
  Snd.load(); G.sfx = Snd.play
  Scene.init(tonumber(os.getenv('CS')) or (web and 3 or mobile and 4 or 6), msaa)
  local function theme() TH = Scene.theme; A.dogSkin, A.ratSkin = TH.dog, TH.rat end
  G.onLevel = function() Scene.build(); theme(); G.banner = 200 end
  load(); resize(); Scene.build(); theme(); G.respawn()
  if love.filesystem.getInfo('dev.lua') then require 'dev' (G, readInput) end
end
function love.update(dt)
  if G.auto then return end
  time = time+dt; acc = acc+math.min(.1, dt)
  if G.st == 'load' then
    if G.drawnLoad then -- ya se ha visto «Cargando»: ahora se construye el nivel
      G.drawnLoad = false
      if G.fresh then G.newGame(G.next) else G.loadLevel(G.next); G.st = 'play'; G.save() end
      acc = 0
    end
    return
  end
  while acc >= 1/60 do readInput(); if I.muteP then Snd.muted = not Snd.muted end G.step(); if G.banner and G.banner > 0 and G.st == 'play' then G.banner = G.banner-1 end acc = acc-1/60 end
end

---------------------------------------------------------------- dibujo
local function txt(s, x, y, size, c, al, w)
  local f = size*S > 70 and 160 or size*S > 28 and 64 or 32
  local k = size/f; w = w or 400
  local ox = al == 'center' and x-w/2 or al == 'right' and x-w or x
  g.setFont(fonts[f])
  D.col('#140c2c', .85); for _, o in ipairs{{-1,0},{1,0},{0,-1},{0,1.6}} do g.printf(s, ox+o[1]*size*.055, y+o[2]*size*.055, w/k, al or 'left', 0, k) end
  D.col(c or '#ffffff'); g.printf(s, ox, y, w/k, al or 'left', 0, k)
end
local function catPose(p)
  if p.climb then return 'climb', p.anim*2 end
  if not p.ground then return p.vy < 0 and 'jump' or 'fall', 0 end
  if p.crouch then return 'crouch', 0 end
  if math.abs(p.vx) > .2 then return 'walk', p.anim end
  return 'stand', 0
end
local function world()
  local t, pl, W = time, G.pl, G.VW
  local X, Y = G.cam.x, G.cam.y
  if G.shake > 0 then X = X+math.sin(G.shake*2.6)*G.shake*.22; Y = Y+math.cos(G.shake*3.1)*G.shake*.12 end
  X = math.floor(X*S+.5)/S; Y = math.floor(Y*S+.5)/S
  Scene.sky(W, VH, X, t); Scene.back(W, X, Y, t)
  g.push(); g.translate(-X, -Y)
  Scene.level(W, X, Y); Scene.lights(W, X, t); Scene.ropes(X, W, t, pl)
  for i, cp in ipairs(L.cps) do local x = cp.x*TS+8; if x > X-100 and x < X+W+100 then A.lamp(x, (cp.y or L.GY)*TS, G.lit[i], t, TH.lamp) end end
  local function seen(e) return e.x > X-40 and e.x < X+W+40 end
  for _, e in ipairs(G.ents) do if seen(e) then
    if e.t == 'nb' then A.neighbour(e, e.x, e.y, t)
    elseif e.t == 'fish' then A.fish(e.x, e.y, t) elseif e.t == 'milk' then A.milk(e.x, e.y, t)
    elseif e.t == 'goal' then
      D.glow('#ffc766', e.x+6, e.y+8, 60+6*math.sin(t*3), .6)
      local b = math.sin(t*5)*2.4; D.col('#3a2030'); g.polygon('fill', e.x-1.6, e.y-50+b, e.x+13.6, e.y-50+b, e.x+6, e.y-40.6+b); D.col('#ffe27a'); g.polygon('fill', e.x+.4, e.y-49+b, e.x+11.6, e.y-49+b, e.x+6, e.y-42.2+b)
    end
  end end
  for _, k in ipairs(G.crates) do if k.st ~= 'held' and seen(k) then if k.st == 'rest' then D.shadow(k.x+7, k.y+14.2, 11, 2.2, .6) end A.crate(k.x, k.y-k.lift, k.rot) end end
  for _, e in ipairs(G.ents) do if (e.t == 'dog' or e.t == 'rat') and seen(e) then if not e.dead then D.shadow(e.x+e.w/2, e.y+e.h, e.w*.85, 2.4, .7) end A[e.t](e, e.x, e.y, t) elseif e.t == 'pot' then A.pot(e.x+4, e.y+4, e.rot) end end
  -- Bigotes
  if pl.ground then D.shadow(pl.x+5, pl.y+pl.h+.2, 14, 2.6, .75) end
  D.glow('#b8c4ff', pl.x+5, pl.y+8, 38, .16)
  if G.st ~= 'title' and not (pl.inv > 0 and G.st == 'play' and math.floor(G.frame/5)%2 == 1) then
    if G.st == 'dead' then g.push(); g.translate(pl.x+5, pl.y+9); g.rotate((100-G.tmr)*.07*pl.face); A.cat(0, 13, pl.face, 'fall', 0, t, {hurt=true}); g.pop()
    else local p, a = catPose(pl); A.cat(pl.x+5, pl.y+pl.h, pl.face, p, a, t, {sq=pl.sq, carry=pl.carry, hurt=pl.inv > 70 and pl.hp < 4 and G.st == 'play'}) end
  end
  if pl.carry then local k = pl.carry; local f = math.max(0, k.ft or 0); A.crate(k.x+((k.fx or k.x)-k.x)*f, k.y-k.lift+((k.fy or k.y)-k.y)*f, 0) end
  for _, p in ipairs(G.parts) do A.part(p) end
  if TH.motes then for i = 0, 13 do -- luciérnagas (o polvo, o chispas, según el nivel)
    local fx, fy = X+(i*61.7+math.sin(t*.4+i)*18-X*.2)%(W+20)-10, GYP-18-(i*37)%90+math.sin(t*.9+i*2)*7
    D.glow(TH.motes, fx, fy, 3.2, .35+.35*math.sin(t*2.2+i*1.7))
  end end
  for _, p in ipairs(G.pops) do txt(p.t, p.x, p.y-4, 9, D.hex('#ffe27a', math.min(1, p.l/15)), 'center') end
  g.pop()
  return X, Y
end
local function veil(a) g.setColor(.04, .03, .14, a); g.rectangle('fill', 0, 0, G.VW, VH) end
local function hud(k)
  local W, t, pl = G.VW, time, G.pl
  -- la Consola pone su botón de salir (casa) en la esquina superior izquierda: el marcador empieza a su derecha
  local sl = love.window.getSafeArea and love.window.getSafeArea() or 0
  local m = math.max(0, (sl+58-sx)/k)
  for i = 0, 3 do A.heart(m+13+i*13, 13, 1.12, i < pl.hp) end
  g.push(); g.translate(m+75, 22); g.scale(.6); A.cat(0, 0, 1, 'stand', 0, 1); g.pop(); txt('×'..math.max(G.lives, 0), m+84, 5.5, 11)
  A.fish(m+108, 9.6, 0); txt(G.fish..'/'..L.fishTotal, m+124, 5.5, 11)
  txt(tostring(G.score), W-9-((showPad and not portrait) and 34 or 0), 5.5, 11, '#ffffff', 'right')
end
local function overlay()
  local W, t, c = G.VW, time, G.VW/2
  local go = showPad and 'Toca' or 'Pulsa Intro o A'
  local on = math.sin(t*4) > -.4
  if G.st == 'title' then
    veil(.5); D.glow('#ffb04e', c, 82, 120, .35, 70)
    txt('Bigotes', c, -6, 40, '#ffb054', 'center')
    local cont = G.resume and G.sel == L.n
    txt('Nivel '..G.sel..' de '..L.COUNT, c, 40, 10, '#cfd2ff', 'center'); txt(L.names[G.sel], c, 51, 14, '#fff0d8', 'center', 300)
    for _, s in ipairs{-1, 1} do local ax = c+s*(W*.5-22); D.col('#140c2c', .85); g.polygon('fill', ax+s*9, 62, ax-s*5, 52.5, ax-s*5, 71.5); D.col('#ffe27a'); g.polygon('fill', ax+s*7, 62, ax-s*4, 54.5, ax-s*4, 69.5) end
    g.push(); g.translate(c, 127); g.scale(1.5); D.shadow(0, 0, 14, 2.4, .7); A.cat(0, 0, 1, 'stand', 0, t); g.pop()
    if on then txt(go..(cont and ' para continuar' or ' para jugar'), c, 132, 13, '#ffe27a', 'center') end
    txt(showPad and 'Toca las flechas para elegir nivel' or 'Flechas para elegir nivel', c, 153, 9, '#cfd2ff', 'center')
  elseif G.st == 'load' then veil(.75); txt('Cargando…', c, 70, 22, '#fff0d8', 'center'); G.drawnLoad = true
  elseif G.st == 'clear' then
    veil(.5); txt('¡Nivel superado!', c, 22, 25, '#ffb054', 'center'); txt(L.name, c, 56, 12, '#fff0d8', 'center', 300)
    txt('Pescados: '..G.fish..' de '..L.fishTotal..'   Bonus: '..(G.bonus or 0), c, 74, 11, '#fff0d8', 'center', 300)
    g.push(); g.translate(c, 130); g.scale(1.4); D.shadow(0, 0, 14, 2.4, .7); A.cat(0, 0, 1, 'stand', 0, t); g.pop()
    if on and G.tmr <= 0 then txt(go..' para seguir: '..L.names[L.n+1], c, 140, 11, '#ffe27a', 'center', 320) end
  elseif G.st == 'play' and G.banner and G.banner > 0 then
    local a = math.min(1, G.banner/30, (200-G.banner)/20)
    txt('Nivel '..L.n, c, 30, 11, D.hex('#cfd2ff', a), 'center'); txt(L.name, c, 42, 18, D.hex('#ffe9c0', a), 'center', 320)
  elseif G.st == 'pause' then veil(.5); txt('Pausa', c, 58, 32, '#ffb054', 'center'); txt(go..' para seguir', c, 98, 12, '#fff0d8', 'center')
  elseif G.st == 'over' then veil(.65); txt('Fin de la partida', c, 46, 26, '#ffb054', 'center'); txt('Puntos: '..G.score, c, 84, 14, '#fff0d8', 'center'); if on then txt(go..' para reintentar', c, 112, 12, '#ffe27a', 'center') end
  elseif G.st == 'win' then
    veil(.5); txt('¡Bigotes llegó a casa!', c, 20, 25, '#ffb054', 'center'); txt('Puntos: '..G.score, c, 54, 14, '#fff0d8', 'center'); txt('Pescados: '..G.fish..' de '..L.fishTotal, c, 72, 12, '#fff0d8', 'center')
    g.push(); g.translate(c, 134); g.scale(2.2); D.shadow(0, 0, 14, 2.4, .7); A.cat(0, 0, 1, 'crouch', 0, t); g.pop()
    if on then txt(go..' para jugar otra vez', c, 146, 12, '#ffe27a', 'center') end
  end
end
local function pad()
  if not showPad or G.st ~= 'play' then return end
  for _, b in ipairs(buttons()) do
    local on = false; for _, t in pairs(touches) do if t == b.a then on = true end end
    g.setColor(.12, .1, .3, on and .75 or .42); g.circle('fill', b.x, b.y, b.r, 48)
    g.setColor(1, .9, .75, on and 1 or .6); g.setLineWidth(math.max(1.5, b.r*.05)); g.circle('line', b.x, b.y, b.r, 48)
    if b.txt then local f = fonts[32]; local k = b.r*.46/32; g.setFont(f); g.print(b.txt, b.x, b.y, 0, k, k, f:getWidth(b.txt)/2, f:getHeight()/2)
    else local q = b.r*.42; g.push(); g.translate(b.x, b.y); g.rotate(b.d); g.polygon('fill', q, 0, -q*.7, -q, -q*.7, q); g.pop() end
  end
end
function love.draw()
  if G.auto then time = G.frame/60 end
  g.setCanvas{scene, stencil=true}; g.clear(0, 0, 0, 1); g.push(); g.scale(S); g.setLineStyle('smooth'); g.setLineJoin('bevel')
  local X, Y = world()
  g.pop(); g.setCanvas()
  local bw, bh, sw, shh = b1:getWidth(), b1:getHeight(), scene:getWidth(), scene:getHeight()
  g.setColor(1, 1, 1); g.setBlendMode('replace', 'premultiplied')
  g.setShader(blur); blur:send('cut', .5); blur:send('dir', {1.6/bw, 0}); g.setCanvas(b1); g.draw(scene, 0, 0, 0, bw/sw, bh/shh)
  blur:send('cut', 0); blur:send('dir', {0, 1.6/bh}); g.setCanvas(b2); g.draw(b1)
  blur:send('dir', {2.6/bw, 0}); g.setCanvas(b1); g.draw(b2); blur:send('dir', {0, 2.6/bh}); g.setCanvas(b2); g.draw(b1)
  g.setCanvas(); g.setShader(final)
  final:send('bloom', b2); final:send('gy', (GYP+8-Y)/VH); final:send('px', X/G.VW); final:send('time', time); final:send('refl', TH.refl or .42)
  g.draw(scene, sx, sy, 0, scaleOut); g.setShader(); g.setBlendMode('alpha')
  local k = scaleOut*S
  g.push(); g.translate(sx, sy); g.scale(k)
  if G.st ~= 'title' then hud(k) end
  overlay(); g.pop(); pad()
end
