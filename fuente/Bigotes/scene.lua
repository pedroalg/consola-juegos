-- La escena: fondos con profundidad y niebla, decorado por piezas, mapa de luz, lluvia y primer plano.
local g = love.graphics
local D, L = require 'dibujo', require 'level'
local TS, GYP, LH = L.TS, L.GY*L.TS, L.LH
local pz, cap, tex, col, hex = D.pz, D.cap, D.tex, D.col, D.hex
local sin, cos, floor, abs, max, min = math.sin, math.cos, math.floor, math.abs, math.max, math.min
local Sc = {list={}, lights={}, emit={}, front={}}
local H = 180
local th, W
local function hs(n) local v = sin(n*127.1+311.7)*43758.5453; return v-floor(v) end
Sc.hs = hs

function Sc.init()
  D.init()
  Sc.sky = D.shader[[
    extern vec3 c1; extern vec3 c2; extern vec4 moon; extern vec3 mc; extern vec3 cc; extern float ca; extern float stars; extern float t; extern float px; extern float flash; extern float asp;
    float h2(vec2 p) { p = fract(p*vec2(123.34, 456.21)); p += dot(p, p+45.32); return fract(p.x*p.y); }
    float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h2(i), h2(i+vec2(1,0)), f.x), mix(h2(i+vec2(0,1)), h2(i+vec2(1,1)), f.x), f.y); }
    float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a*ns(p); p = p*2.03+vec2(17.1, 9.2); a *= 0.5; } return s; }
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      vec2 p = vec2(tc.x*asp, tc.y); float k = smoothstep(0.0, 0.85, tc.y);
      vec3 c = mix(c1, c2, k*k*0.75+k*0.25);
      vec2 g1 = floor(p*95.0); float s = h2(g1+3.1); vec2 f = fract(p*95.0)-0.5;
      c += vec3(0.85, 0.9, 1.0)*stars*step(0.965, s)*smoothstep(0.28, 0.0, length(f))*(0.55+0.45*sin(t*1.7+s*900.0))*(1.0-k)*1.1;
      vec2 cp = vec2(p.x*1.5+px+t*0.006, p.y*3.6);
      float w = fbm(cp+fbm(cp*1.3+t*0.01)*0.9); float cl = smoothstep(0.42, 0.78, w)*ca;
      if (moon.z > 0.0) {
        vec2 mp = vec2(moon.x*asp, moon.y); float d = length(p-mp); vec2 q = (p-mp)/moon.z;
        float disc = smoothstep(moon.z, moon.z*0.965, d); float cr = 0.80+0.26*fbm(q*2.1+4.0); 
        cr -= 0.12*smoothstep(0.24, 0.16, length(q-vec2(-0.3, 0.12)))+0.10*smoothstep(0.17, 0.1, length(q-vec2(0.36, -0.3)))+0.08*smoothstep(0.3, 0.2, length(q-vec2(0.2, 0.42)));
        c = mix(c, mc*cr*(1.08-0.3*length(q+vec2(0.35, 0.25))), disc*(1.0-cl*0.55));
        c += mc*(0.32*exp(-max(d-moon.z, 0.0)*7.0)+0.22*exp(-max(d-moon.z, 0.0)*2.2))*(1.0-disc)*(0.6+0.7*cl);
        cl *= 0.75+0.5*exp(-d*3.0);
      }
      c = mix(c, cc*(0.65+0.6*w), cl*0.8*(1.0-0.35*k));
      c += vec3(0.75, 0.82, 1.0)*flash*(0.35+cl);
      return vec4(c, 1.0);
    }]]
  Sc.bg = D.shader[[
    extern Image zmap; extern Image lm; extern vec2 res; extern vec3 tint; extern vec3 fog; extern vec2 fk; extern vec2 hy; extern float lit; extern float flash; extern vec2 gs;
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      float z = Texel(zmap, tc).r; float a = smoothstep(0.02, 0.24, z); if (a <= 0.0) discard;
      float n = clamp((z-0.25)/0.75, 0.0, 1.0); vec3 c = Texel(tex, tc).rgb; float br = max(c.r, max(c.g, c.b));
      vec3 warm = c*smoothstep(0.55, 0.95, br)*step(c.b, c.r*0.9);
      c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, gs.y)*tint*gs.x; vec3 li = Texel(lm, sc/res).rgb; li = mix(vec3(dot(li, vec3(0.33))), li, 0.7); c += c*li*lit;
      float f = clamp(mix(fk.y, fk.x, 1.0-n)+smoothstep(hy.x, hy.y, sc.y/res.y)*0.35*(1.0-lit*0.12), 0.0, 1.0);
      c = mix(c, fog*(1.0+flash*1.6), f)+warm*vec3(1.0, 0.78, 0.5)*(1.0-f*0.72)*(lit > 0.5 ? 0.12 : 0.6);
      return vec4(c, a)*color;
    }]]
  Sc.luz = D.shader[[
    extern Image lm; extern vec2 off; extern vec3 rim; extern float flash;
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      vec4 c = Texel(tex, tc); if (c.a <= 0.003) discard;
      vec3 l = Texel(lm, tc).rgb*2.0; float e = c.a*(1.0-Texel(tex, tc+off).a); float e2 = c.a*(1.0-Texel(tex, tc+off*2.2).a);
      vec3 o = c.rgb*(l+flash*vec3(0.6, 0.7, 0.9))+rim*(e*0.42+e2*0.16)*(0.35+dot(c.rgb, vec3(0.6)));
      return vec4(o, c.a);
    }]]
  Sc.agua = D.shader[[
    extern float t; extern vec2 org; extern vec3 c1; extern vec3 c2;
    vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
      float x = tc.x*org.x+org.y, y = tc.y; float w = sin(x*0.35+t*1.6)*0.5+sin(x*0.13-t*1.1+y*6.0)*0.5;
      float top = 0.06+0.035*w; if (y < top) discard;
      float s = pow(max(0.0, sin(x*0.22+sin(y*26.0+t)*1.4+t*0.8)*sin(y*40.0-t*1.3+x*0.1)), 6.0)*(1.0-y);
      vec3 c = mix(c1, c2, smoothstep(0.0, 1.0, y))+c1*s*2.2+c1*smoothstep(top+0.05, top, y)*1.8;
      return vec4(c, 0.93)*color;
    }]]
end
function Sc.resize(w, S)
  W = w
  Sc.S = S; Sc.skyC = g.newCanvas(floor(w*1.6), floor(H*1.6), {dpiscale=1}); Sc.skyC:setFilter('linear', 'linear')
  Sc.lm = g.newCanvas(floor(w*S/4), floor(H*S/4), {dpiscale=1}); Sc.lm:setFilter('linear', 'linear')
  Sc.P = g.newCanvas(floor(w*S), floor(H*S), {dpiscale=1})
end

---------------------------------------------------------------- montaje del nivel
-- cada elemento: capa, x0, x1, función. Se dibujan por orden de capa los que se ven
local function add(z, x0, x1, f) local l = Sc.list; l[#l+1] = {z=z, x0=x0, x1=x1, f=f, n=#l} end
local function piece(z, n, x, y, sx, tint, sy, r) local p = D.data.p[n]; if not p then return end local w = p.w/6*(abs(sx or 1))+20; local ox = p.ox*(sx or 1); add(z, x-w-abs(ox), x+w+abs(ox), function() col(tint or '#ffffff'); pz(n, x, y, sx, sy, r) end); if D.data.p[n..'_e'] then Sc.emit[#Sc.emit+1] = {n=n..'_e', x=x, y=y, sx=sx or 1, k=1} end end
local function light(x, y, r, c, k, o) o = o or {}; o.x, o.y, o.r, o.c, o.k = x, y, r, c, k; o.ph = hs(x+y)*9; Sc.lights[#Sc.lights+1] = o; return o end
Sc.light = light
local WALL = {brick='w_brick', concrete='w_concrete', stone='w_stone', sewer='w_sewer', metal='w_metal', rock='w_rock', sand='w_sand', wood='w_wood'}
local CAPS = {brick='c_cornice', concrete='c_ledge', stone='c_ledge', sewer='c_ledge', metal='c_girder', rock='c_rock', sand='c_sand', wood='c_plank'}
local CT = {metal='#7c98a8', concrete='#e8e0d4', sewer='#a8b89a'}
local PLAT = {plank='c_plank', girder='c_girder', ledge='c_ledge', pipe='c_pipe', awning='c_awning', sand='c_sand'}
local function warm(x, y, k) light(x, y, 46, '#ffa850', k or .5); Sc.emit[#Sc.emit].halo = 24 end

local function building(d)
  local x, y0, w, fl = d.x*16, d.top*16, d.w*16, d.fl; local st = th.bld; local id = d.x*7.3+d.w
  local ruin, arab = st == 'ruin', st == 'arab'
  local wt = ruin and 'w_concrete' or arab and (hs(id) < .5 and 'w_sand' or 'w_plaster') or (hs(id) < .42 and 'w_brick' or 'w_plaster')
  local c = d.col and hex(d.col) or hex(arab and ({'#b88a5c', '#c89c78', '#a87c60'})[floor(hs(id+1)*3)+1] or '#8c8890')
  local k = wt == 'w_brick' and 1 or .62; local b = wt == 'w_brick' and .25 or .5
  local tint = {c[1]*b+(1-b)*k, c[2]*b+(1-b)*k, c[3]*b+(1-b)*k}
  if wt == 'w_plaster' then tint = {c[1]*.95+.16, c[2]*.95+.16, c[3]*.95+.16} end
  add(10, x, x+w, function()
    g.setColor(tint[1], tint[2], tint[3]); tex(wt, x, y0, w, GYP-y0, y0-GYP)
    D.hshade(x, y0, 26, GYP-y0, .5); D.hshade(x+w, y0, -26, GYP-y0, .5)
    for f = 0, fl-1 do D.shade(x, GYP-(f+1)*48+4, w, 20, .62) end
    D.shade(x, GYP, w, -26, .4)
  end)
  if not ruin then for f = 0, fl-1 do for _, q in ipairs{x+3, x+w-3} do piece(11, 'e_quoin', q, GYP-f*48, 1, arab and '#d8b080' or '#c8c4c0') end end end
  if not arab and not ruin and hs(id+5) < .7 then for f = 0, fl-1 do piece(12, 'e_gutter', x+w-13, GYP-f*48, 1, '#c0c8d8') end end
  local dx = d.door >= 0 and x+(d.door+1)*16
  if dx then
    local n = d.goal and 'd_home' or arab and 'd_arab' or ruin and nil or 'd_wood'
    if n then piece(13, n, dx, GYP, 1); warm(dx, GYP-38, d.goal and .9 or .5); if d.goal then light(dx, GYP-14, 80, '#ffb860', .9) end else piece(13, 'r_hole', dx, GYP-14, 1, '#d8d0cc') end
  end
  local nb = {}; for _, e in ipairs(L.spawns) do if e.t == 'nb' and e.x > x and e.x < x+w then nb[#nb+1] = e; piece(13, 'v_open', e.x+7, e.y+22, 1) end end
  local n = max(1, floor((d.w-.6)/2.35))
  for f = 0, fl-1 do for i = 0, n-1 do
    local wx, wy = x+w*(i+.5)/n, GYP-f*48-16; local ok = not (dx and f == 0 and abs(wx-dx) < 33)
    for t = -1, 1 do if L.lad[L.GY-f*3-2][floor(wx/16+t*.8)] then ok = false end end
    for _, e in ipairs(nb) do if abs(e.y+22-wy) < 12 and abs(e.x+7-wx) < 32 then ok = false end end
    local r = hs(id+f*13.7+i*5.1)
    if ok then
      local nme = ruin and 'r_hole' or arab and (r < .5 and 'a_lit' or 'a_dark') or r < .26 and 'v_lit' or r < .48 and 'v_litf' or r < .82 and 'v_dark' or 'v_shut'
      if not (ruin and r < .3) then piece(12, nme, wx, wy, 1, ruin and '#c8c0c0' or '#ffffff') end
      if nme == 'v_lit' or nme == 'v_litf' or nme == 'a_lit' then warm(wx, wy-10, .42) end
    end
  end end
  if not ruin and hs(id+9) < .75 and fl > 1 then local f = 1+floor(hs(id+3)*(fl-1)); piece(14, 'e_ivy', x+(hs(id+4) < .5 and 22 or w-22), GYP-f*48+8, hs(id+6) < .5 and 1 or -1, '#d0e0d0') end
  for f = 1, fl-1 do add(20, x, x+w, function() col(arab and '#e0b888' or ruin and '#c0b8b4' or '#dcd8d4'); cap(ruin and 'c_ledge' or arab and 'c_sand' or 'c_cornice', d.x, d.w, GYP-f*48) end) end
  add(21, x-24, x+w+24, function() col(arab and '#f0c898' or ruin and '#c8c0bc' or '#ffffff'); cap(ruin and 'c_ledge' or arab and 'c_sand' or 'c_tiles', d.x-1, d.w+2, y0) end)
  if not arab and not ruin and y0 > 40 then piece(9, 'e_chimney', x+(d.chim+.5)*16, y0-2, 1); Sc.smoke[#Sc.smoke+1] = {x=x+(d.chim+.5)*16, y=y0-36} end
end
local function wallrect(z, kind, x, y, w, h, tint, below)
  add(z, x, x+w, function()
    col(tint or '#b8b4bc'); tex(WALL[kind] or 'w_brick', x, y, w, h)
    D.hshade(x, y, min(10, w/2), h, .5); D.hshade(x+w, y, -min(10, w/2), h, .5); D.shade(x, y+4, w, 16, .5); if not below then D.shade(x, y+h, w, -min(h, 22), .45) end
  end)
end
local function rope(d) -- cuerda de tender con ropa
  local x0, w, y = d.x*16, d.w*16, d.y*16; local items = {}
  local at = 14; local i = 0
  while at < w-14 do i = i+1; items[#items+1] = {n=({'k_shirt', 'k_pants', 'k_towel'})[floor(hs(d.x+i*3.3)*3)+1], x=at, c=({'#ffffff', '#ffd8c0', '#c8e0ff', '#ffe8a0'})[floor(hs(d.x+i*7.7)*4)+1]}; at = at+17+hs(i+d.x)*9 end
  add(22, x0, x0+w, function(t, pl)
    local on = pl.ground and abs(pl.y+pl.h-y) < 2 and pl.x+10 > x0 and pl.x < x0+w; local px = pl.x+5-x0
    local function sag(u) local s = sin(u/w*math.pi)*3; if on then s = s*.4+(u < px and u/px or (w-u)/(w-px))*2.4 end return y+s+.6 end
    local pts = {}; for k = 0, 24 do pts[#pts+1] = x0+w*k/24; pts[#pts+1] = sag(w*k/24) end
    for _, q in ipairs(items) do local sw = sin(t*1.6+q.x*.09)*.10+(th.wind or 0)*.12*(1+sin(t*2.3+q.x*.05)); col(q.c); pz(q.n, x0+q.x, sag(q.x), .8, .8, sw) end
    col('#1c1820'); g.setLineWidth(1.6); g.line(pts); col('#e8dcc4'); g.setLineWidth(.9); g.line(pts)
  end)
end
local function pit(d)
  local x, w = d.x*16, d.w*16; local k = d.k or th.pit
  if th.pit == 'water' or k == 'oil' then
    local c = hex(th.water or '#1c4c70'); local gm = g.newMesh({{x, GYP+4, 0, 0}, {x+w, GYP+4, 1, 0}, {x+w, LH+4, 1, 1}, {x, LH+4, 0, 1}}, 'fan', 'static')
    Sc.front[#Sc.front+1] = {x0=x, x1=x+w, f=function(t) local s = Sc.agua; g.setShader(s); s:send('t', t); s:send('org', {w, x}); s:send('c1', {c[1]*1.5, c[2]*1.5, c[3]*1.5}); s:send('c2', {c[1]*.35, c[2]*.35, c[3]*.4}); g.setColor(1, 1, 1); g.draw(gm); g.setShader(D.base) end}
  else
    add(4, x, x+w, function() D.shade(x, LH, w, -52, .95); D.hshade(x, GYP+5, 14, LH-GYP, .8); D.hshade(x+w, GYP+5, -14, LH-GYP, .8) end)
  end
  if k == 'barrier' then piece(24, 'o_barrier', x-14, GYP, .62); piece(24, 'o_barrier', x+w+14, GYP, -.62) end
end
local PROP = {cone='o_cone', barrel='o_barrel', rack='o_rack', bones='o_bones', rubble='o_rubble', crates='o_crates', boat='o_boat', buoy='o_buoy', lighthouse='o_lighthouse', cactus='o_cactus', derrick='o_derrick', statue='o_statue', amphora='o_amphora', palm='o_palm', stall='o_stall'}
function Sc.build()
  th = L.theme; Sc.theme = th
  local t = th; local kinds = {gato=true, pez=true, corazon=true, vecina=true, [t.dog or 'perro']=true, [t.rat or 'rata']=true, [t.fly or 'cuervo']=true, cuervo=L.n <= 3 or t.fly == nil or t.fly == 'cuervo', pezoro=L.golds > 0, mastin=L.n == 3, nube=Sc.co or L.n == 2 or L.n == 3}
  D.drop({[t.far[1]]=true, [t.far[1]..'_z']=true, [t.mid and t.mid[1] or '']=true, [(t.mid and t.mid[1] or '')..'_z']=true}, kinds); D.clearTex()
  Sc.list, Sc.lights, Sc.emit, Sc.front, Sc.smoke, Sc.fires = {}, {}, {}, {}, {}, {}
  local pits = {}
  for _, d in ipairs(L.deco) do
    local x, w, y = d.x*16, (d.w or 1)*16, (d.y or L.GY)*16
    if d.t == 'bld' then building(d)
    elseif d.t == 'lad' then for r = d.y1, d.y2, 3 do local n = min(3, d.y2-r+1); add(25, x-6, x+22, function() col('#ffffff'); D.cut('l_ladder', 0, 22.4, x+8-11.2, (r+3)*16, 1, 0, n*16) end) end
    elseif d.t == 'fence' then
      add(23, x, x+w, function() local h = d.h*16; for i = 0, d.w-1, 4 do local n = min(4, d.w-i); col('#d8d0cc'); D.cut('f_fence', 0, n*16, x+i*16, GYP-h+48, 1, 0, h+5.4) end D.shade(x, GYP, w, -18, .5) end)
    elseif d.t == 'wall' then wallrect(23, 'brick', x, GYP-d.h*16, w, d.h*16, '#c8b8b8'); add(24, x-8, x+w+8, function() col('#e0dcd8'); cap('c_cornice', d.x, d.w, GYP-d.h*16) end)
    elseif d.t == 'bin' then piece(24, 'o_bin', x+8, GYP, .86)
    elseif d.t == 'bench' then piece(24, 'o_bench', x+w/2, GYP, 1, '#ffffff', 1)
    elseif d.t == 'line' then rope(d)
    elseif d.t == 'pit' then pits[#pits+1] = d; pit(d)
    elseif d.t == 'tree' then piece(8, 'o_tree', x+8, GYP, hs(d.x) < .5 and 1.25 or -1.25, '#c0c8d0', 1.25)
    elseif d.t == 'rail' then add(7, x, x+w, function() for i = 0, d.w-1, 4 do local n = min(4, d.w-i); col('#a0a8b8'); D.cut('o_rail', 0, n*16, x+i*16, GYP) end end)
    elseif d.t == 'scaf' then
      for l = 0, d.n-1 do for i = 0, d.w, max(2, floor(d.w/3+.5)) do piece(9, 's_pole', x+min(i, d.w)*16, GYP-l*48, 1, '#c8c8d0') end end
      add(8, x, x+w, function() col('#5a6478'); g.setLineWidth(1.4); for l = 0, d.n-1 do g.line(x, GYP-l*48, x+w, GYP-l*48-48) end end)
      for l = 1, d.n do add(21, x-6, x+w+6, function() col('#ffffff'); cap('c_plank', d.x, d.w, GYP-l*48) end) end
    elseif d.t == 'plat' then local k = d.k or th.plat; local n = PLAT[k]
      if n then add(21, x-8, x+w+8, function() col(k == 'pipe' and '#c8d4d8' or '#f0ece8'); cap(n, d.x, d.w, y) end)
        if th.under and y < GYP-32 and k ~= 'pipe' then local a, b = x+10, x+w-10; add(6, x, x+w, function() col('#2c2830'); g.setLineWidth(1); g.line(a, y, a, 0); g.line(b, y, b, 0) end) end end
    elseif d.t == 'block' then local k = d.k or th.block; wallrect(18, k, x, y, w, d.h*16, '#bcb8c0'); add(19, x-8, x+w+8, function() col(CT[k] or '#e8e4e0'); cap(CAPS[k], d.x, d.w, y) end)
    elseif d.t == 'ceil' then local k = th.ceil or 'stone'; wallrect(18, k, x, 0, w, d.h*16, '#80808c', true); add(19, x-8, x+w+8, function() D.shade(x, d.h*16, w, -30, .5); col(k == 'metal' and '#6c8898' or '#a8a4ac'); cap(CAPS[k], d.x, d.w, d.h*16, -1) end)
    elseif d.t == 'exit' then piece(13, 'salida', x+24, y, 1); light(x+24, y-22, 95, '#ffb860', 1); Sc.exit = {x+24, y}
    elseif d.t == 'prop' then local k = d.k
      if k == 'torch' then piece(12, 'l_torch', x+8, y, .9); light(x+8, y-42, 84, '#ff9a40', 1, {fire=true}); Sc.fires[#Sc.fires+1] = {x=x+8, y=y-39}
      elseif k == 'column' then
        local n = (d.h or 8)*16; local c = th.block == 'sand' and '#d8b080' or '#a8acb8'
        for q = 16, n-16, 32 do piece(8, 'o_colshaft', x+8, y-q, 1.15, c, 1) end; piece(9, 'o_colbase', x+8, y, 1.15, c); piece(9, 'o_colcap', x+8, y-n, 1.15, c)
      elseif k == 'pipev' then local n = d.h or 8; for q = 0, n-1, 2 do piece(8, 'o_pipev', x+8, y-q*16, 1, '#a8b8c0') end; piece(9, 'o_valve', x+8, y-46, .9); if th.steam then Sc.smoke[#Sc.smoke+1] = {x=x+18, y=y-n*8, steam=true} end
      else local s = (k == 'lighthouse' and 1) or (k == 'boat' and 1.1) or 1
        local yy = (k == 'boat' or k == 'buoy') and y+9 or y
        if k == 'boat' or k == 'buoy' then add(6, x-60, x+70, function(tt) col('#ffffff'); pz(PROP[k], x+8, yy+sin(tt*1.2+x)*1.8, s, s, sin(tt*.9+x)*.04) end)
        else piece(k == 'derrick' and 6 or k == 'lighthouse' and 5 or 9, PROP[k], x+(k == 'stall' and 32 or k == 'derrick' and 40 or 8), yy, s, k == 'derrick' and '#c0b8b8' or '#f0ecec') end
        if k == 'buoy' then light(x+8, y-14, 40, '#ff7040', .7, {blink=true}) end
        if k == 'lighthouse' then Sc.beam = {x+8, y-174}; light(x+8, y-174, 120, '#ffe8b0', 1) end
        if k == 'stall' then warm(x+32, y-34, .45) end
      end
    end
  end
  if not th.exitKeep then end
  -- suelo por tramos entre hoyos
  table.sort(pits, function(a, b) return a.x < b.x end); local at = 0; pits[#pits+1] = {x=L.COLS+2, w=0}
  for _, p in ipairs(pits) do
    local a, b = at*16, p.x*16
    if b > a then local last = a; while last < b do local x0, x1 = last, min(b, last+512); local first, fin = x0 == a, x1 == b
      add(30, x0, x1, function() g.setColor(1, 1, 1); D.tex(th.ground, x0, GYP-8, x1-x0, 44.8, 0)
        if th.ground ~= 'g_pier' then if first and a > 0 then D.hshade(a, GYP-5, 12, 46, .75) end if fin then D.hshade(b, GYP-5, -12, 46, .75) end end
        D.shade(x0, GYP+34, x1-x0, -26, .55) end); last = x1 end end
    at = p.x+p.w
  end
  for i, cp in ipairs(L.cps) do piece(15, th.lamp, cp.x*16+8, (cp.y or L.GY)*16, 1) ; for k = #Sc.emit, 1, -1 do if Sc.emit[k].x == cp.x*16+8 and Sc.emit[k].n == th.lamp..'_e' then Sc.emit[k].cp = i break end end end
  table.sort(Sc.list, function(a, b) if a.z ~= b.z then return a.z < b.z end return a.n < b.n end)
  -- el faro solo existe en su nivel
  if th.fly ~= 'gaviota' then Sc.beam = nil end
  Sc.drops = {}; for i = 1, 110 do Sc.drops[i] = {hs(i)*400, hs(i+50)*190, .6+hs(i+99)*.7} end
  -- primer plano: siluetas desenfocadas
  Sc.fg = {}; local x = 60; local i = 0
  while x < L.LW*1.45 do i = i+1; local n = 'fg_'..th.fg[i%#th.fg+1]; Sc.fg[i] = {n=n, x=x, s=2.6+hs(i)*1.1, f=hs(i+7) < .5 and -1 or 1}; x = x+330+hs(i+3)*300 end
end

---------------------------------------------------------------- dibujo por capas
local function v3(c) c = hex(c); return {c[1], c[2], c[3]} end
local function lin(c, k) c = hex(c); return {c[1]*k, c[2]*k, c[3]*k} end
Sc.flash = 0
function Sc.lightmap(X, Y, t, G)
  local S = Sc.S/4
  g.setCanvas(Sc.lm); local a = hex(th.amb); g.clear(a[1]*.5, a[2]*.5, a[3]*.5, 1)
  g.push(); g.origin(); g.scale(S); g.translate(-X, -Y); g.setBlendMode('add')
  local function li(x, y, r, c, k, ry) if x > X-r and x < X+W+r and y > Y-r and y < Y+H+r then D.glow(c, x, y, r*1.5, k*.62, ry and ry*1.5) end end
  for _, l in ipairs(Sc.lights) do local k = l.k; if l.fire then k = k*(.86+.14*sin(t*13+l.ph)*sin(t*7.3+l.ph)) elseif l.blink then k = k*max(0, sin(t*2.4+l.ph)) end; li(l.x, l.y, l.r, l.c, k) end
  for i, cp in ipairs(L.cps) do if G.lit[i] then local x, y = cp.x*16+8, (cp.y or L.GY)*16; local fl = th.lamp == 'l_torch' and .9+.1*sin(t*12+i) or 1; li(x, y-(th.lamp == 'l_lamp' and 58 or 42), 100, th.lampc, 1*fl); li(x, y-6, 62, th.lampc, .45*fl, 30) end end
  for _, e in ipairs(G.ents) do
    if e.t == 'gold' then li(e.x+6, e.y+4, 34, '#ffc040', .8) elseif e.t == 'ember' or e.t == 'thief' then li(e.x+6, e.y+6, 90, '#ff9a40', 1.2)
    elseif e.t == 'fish' and not e.dead then li(e.x+6, e.y+4, 20, '#60b8ff', .5) elseif e.t == 'milk' then li(e.x+3, e.y+5, 20, '#ffffff', .5)
    elseif e.t == 'nb' and e.show > 0 then li(e.x+7, e.y+8, 44, '#ffc070', .9)
    elseif e.hp and not e.dead then li(e.x+e.w/2, e.y+e.h/2, 30, '#e8e0ff', .42) end end
  for _, p in ipairs(G.pls) do li(p.x+5, p.y+6, 62, th.under and '#fff0dc' or th.rim, th.under and .62 or .4) end
  for _, q in ipairs(G.parts) do if q.kind == 'spark' or q.kind == 'flash' or q.kind == 'star' then li(q.x, q.y, 20, q.kind == 'spark' and '#90c8ff' or '#ffd080', (q.kind == 'flash' and .7 or .10)*q.l/q.m) end end
  g.setBlendMode('alpha'); g.pop()
end
local function layer(b, px, X, Y, y, k, t)
  local i, z = D.img(b[1]), D.img(b[1]..'_z'); local bw, bh = D.data.bg[b[1]].w, D.data.bg[b[1]].h; local un = b[1]:match('^in_') and .25 or b[1]:match('lejos') and 1/3 or .25
  local s = Sc.bg; g.setShader(s); s:send('zmap', z); s:send('lm', Sc.lm); s:send('res', {Sc.P:getDimensions()}); s:send('tint', v3(b[2])); s:send('fog', v3(b[3])); s:send('fk', {b[4], b[5]}); s:send('lit', k); s:send('gs', th.under and {1.15, .42} or px > .2 and {1.35, .62} or {1.6, .8}); s:send('hy', th.under and {2, 3} or {.35, 1.05}); if s:hasUniform('flash') then s:send('flash', Sc.flash) end
  g.setColor(1, 1, 1); local w = bw*un; local x = -((X*px)%w)
  while x < W do g.draw(i, x, y, 0, un); x = x+w end
  g.setShader(D.base)
end
local function mist(X, Y, t, y, a, px, h)
  g.setBlendMode('add'); for i = 0, 6 do local w = 200; local x = (i*110-X*px+t*(5+i%3*2))%(W+260)-130; D.glow(th.mist[1], x, y+sin(t*.3+i*1.9)*5+(i%2)*9, w*.8, a, h) end g.setBlendMode('alpha')
end
function Sc.drawBack(X, Y, t, G)
  local sh = Sc.sky
  if not th.under then
    g.setCanvas(Sc.skyC); g.push(); g.origin(); g.setShader(sh); local m = th.moon
    sh:send('c1', v3(th.sky[1])); sh:send('c2', v3(th.sky[2])); sh:send('moon', m and {m[1]-X*.00002, m[2]+(172-Y)*.0003, m[3], 0} or {0, 0, 0, 0}); sh:send('mc', v3(th.moonc or '#ffffff')); sh:send('cc', v3(th.clouds[1])); sh:send('ca', th.clouds[2]); sh:send('stars', th.stars); sh:send('t', t); sh:send('px', X*.0004); sh:send('flash', Sc.flash); sh:send('asp', W/H)
    g.setColor(1, 1, 1); g.draw(D.px, 0, 0, 0, Sc.skyC:getWidth()/2, Sc.skyC:getHeight()/2); g.setShader(D.base); g.pop()
    g.setCanvas(Sc.main); g.setColor(1, 1, 1); g.draw(Sc.skyC, 0, 0, 0, W/Sc.skyC:getWidth(), H/Sc.skyC:getHeight())
    local up = 172-Y
    layer(th.far, .10, X, Y, H-304+64+up*.10, .0, t); mist(X, Y, t, 128+up*.12, th.mist[2]*.8, .16, 34)
    if th.cranes then col('#30283e', .8); for i = 0, 5 do local x = (i*260-X*.24)%1500-150; local y = 30+up*.2; g.setLineWidth(3); g.line(x, 200, x, y); g.line(x-34, y+6, x+96, y+6); g.setLineWidth(1); g.line(x, y-14, x+92, y+5); g.line(x, y-14, x-32, y+5); g.line(x+70, y+6, x+70, y+34+sin(t*.5+i)*3) end; g.setBlendMode('add'); for i = 0, 5 do D.glow('#ff4030', (i*260-X*.24)%1500-150, 16+up*.2, 8, max(0, sin(t*2+i))) end g.setBlendMode('alpha') end
    layer(th.mid, .36, X, Y, H-304+66+up*.30, .25, t); mist(X, Y, t, 168+up*.34, th.mist[2], .5, 40)
    if Sc.beam and th.storm then g.setBlendMode('add'); for s = 0, 1 do local a = t*.7+s*math.pi; local k = cos(a); D.col('#fff0c0', .12*(.35+abs(k))); g.draw(D.cone, Sc.beam[1]-X, Sc.beam[2]-Y, k > 0 and -math.pi/2 or math.pi/2, .5+.35*(1-abs(k)), 2.6*max(.2, abs(k)), 64, 0) end g.setBlendMode('alpha') end
  else
    g.setCanvas(Sc.main); g.clear(0, 0, 0, 1)
    layer(th.far, .5, X, Y, -Y*.5, 1.1, t); mist(X, Y, t, 150, th.mist[2], .6, 50)
    g.setBlendMode('add'); for i = 0, 4 do local x = (i*192+96-X*.5)%960-200; D.col(th.rim, .10+.03*sin(t*.4+i)); g.draw(D.cone, x+40, -34, .22, 1.1, 1.75, 64, 0) end g.setBlendMode('alpha')
  end
  -- humo de chimeneas
  for i, s in ipairs(Sc.smoke) do if not s.steam and s.x > X-60 and s.x < X+W+60 and th.smoke then for k = 0, 6 do local a = (t*.16+k/7+i*.13)%1; D.glow(th.clouds[1], s.x-X+a*a*34+sin(t+k+i)*2, s.y-Y-a*58, 4+a*17, .30*(1-a)*min(1, a*6)) end end end
end
function Sc.drawLevel(X, t, G, z0, z1)
  for _, e in ipairs(Sc.list) do if e.z >= z0 and e.z < z1 and e.x1 > X-4 and e.x0 < X+W+4 then e.f(t, G.pl) end end
end
function Sc.drawFrontWater(X, t) for _, e in ipairs(Sc.front) do if e.x1 > X-12 and e.x0 < X+W+12 then e.f(t) end end end
-- luces encendidas, halos, conos, fuego, vapor
function Sc.drawEmit(X, Y, t, G)
  g.setBlendMode('add')
  for _, e in ipairs(Sc.emit) do if e.x > X-90 and e.x < X+W+90 and (not e.cp or G.lit[e.cp]) then g.setColor(1, 1, 1, .95); pz(e.n, e.x, e.y, e.sx, abs(e.sx)); if e.halo then D.glow('#ffa850', e.x, e.y-10, 34, .15) end end end
  for i, cp in ipairs(L.cps) do local x, y = cp.x*16+8, (cp.y or L.GY)*16
    if G.lit[i] and x > X-120 and x < X+W+120 then
      local hy = th.lamp == 'l_lamp' and 59 or th.lamp == 'l_torch' and 42 or 45
      D.glow(th.lampc, x, y-hy, 60, .22); D.glow('#fff0c8', x, y-hy, 15, .4)
      if th.lamp ~= 'l_torch' then D.col(th.lampc, .26); g.draw(D.cone, x, y-hy-3, 0, .62, (hy+6)/128, 64, 0) else Sc.fire(x, y-hy+3, t) end
    end end
  for _, f in ipairs(Sc.fires) do if f.x > X-40 and f.x < X+W+40 then Sc.fire(f.x, f.y, t); D.glow('#ff9a3c', f.x, f.y-4, 46, .2) end end
  if Sc.exit then local e = Sc.exit; if L.deco then D.glow('#ffc070', e[1], e[2]-18, 62, .22+.05*sin(t*2)) end end
  for _, s in ipairs(Sc.smoke) do if s.steam and s.x > X-60 and s.x < X+W+60 then for k = 0, 5 do local a = (t*.7+k/6)%1; D.glow('#a0b8c0', s.x+a*30, s.y-a*14+sin(t*3+k)*2, 4+a*14, .13*(1-a)) end end end
  g.setBlendMode('alpha')
end
function Sc.fire(x, y, t)
  for k = 0, 8 do local a = (t*1.7+k/9)%1; local s = (1-a); D.glow(a < .35 and '#ffe890' or '#ff7a20', x+sin(t*9+k*2.4)*2.4*a, y-a*17, 1.5+6*s, .55*s) end
end
-- tiempo atmosférico y primer plano (en coordenadas de pantalla)
function Sc.drawFront(X, Y, t, dt)
  if th.rain > 0 then
    g.setBlendMode('add'); g.setLineWidth(.55)
    for i, d in ipairs(Sc.drops) do local v = d[3]; local y = (d[2]+t*430*v)%(H+30)-15; local x = (d[1]-t*70*v-X*v)%(W+30)-15; col('#a8c0ff', .10+.16*v*v); g.line(x, y, x-2.2*v, y+13*v) end
    local gy = GYP-Y; for i = 1, 26 do local k = floor(t*2.6+i*.37); local a = (t*2.6+i*.37)%1; local x = (hs(k*3.1+i*9.7)*(W+X*0)+0); local y = gy+1+hs(k+i*2.3)*26; if y < H then col('#c0d4ff', .32*(1-a)); g.ellipse('line', x, y, 1+a*4.5, .4+a*1.5) end end
    g.setBlendMode('alpha')
  end
  if th.embers then g.setBlendMode('add'); for i = 1, 26 do local x = (i*61.7+t*(14+i%5*4)-X*.8)%(W+20)-10; local y = H+10-((i*37+t*(12+i%7*3))%(H+30)); D.glow('#ff8040', x+sin(t*2+i)*4, y, 2.2+i%3*.6, .5+.4*sin(t*5+i)) end g.setBlendMode('alpha') end
  if th.sandy then for i = 1, 14 do local x = (i*83+t*(70+i%4*22)-X*1.1)%(W+260)-130; D.glow('#f0c090', x, GYP-Y-6+(i*29)%40-20+sin(t+i)*4, 90, .055, 9) end end
  if th.motes then g.setBlendMode('add'); for i = 0, 17 do local x = (i*61.7+sin(t*.4+i)*18-X*(.7+i%3*.25))%(W+20)-10; local y = 20+(i*37)%140+sin(t*.6+i*2)*9; D.glow(th.motes, x, y, 1.6+(i%4)*.7, .20+.22*sin(t*1.6+i*1.7)) end g.setBlendMode('alpha') end
  if th.drip then col('#b0ffc0', .5); for i = 0, 5 do local a = (t*.8+i*.37)%1; g.ellipse('fill', (i*97-X)%(W+40)-20, 30+a*a*150, .5, 1.6) end end
  mist(X, Y, t, H-6+(172-Y)*.8, th.mist[2]*.6, 1.2, 26)
  for _, f in ipairs(Sc.fg) do local x = f.x-X*1.45; if x > -190 and x < W+190 then
    local p = D.data.p[f.n]; if p then local sy = f.s; local hang = f.n == 'fg_e_ivy' or f.n == 'fg_c_pipe'; local h = p.h/6*sy; g.setColor(1, 1, 1, .93); pz(f.n, f.f < 0 and x+p.w/12*sy or x-p.w/12*sy, hang and -h*.55 or H-h*.34+(172-Y)*.5, f.f*sy, sy) end end end
end
return Sc
