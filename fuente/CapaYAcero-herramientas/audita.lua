-- Repaso de movimientos: lo llama prueba.lua con AUDITA=1. Mide, de lo que se ve en pantalla, quién se queda de poste,
-- quién corre sin avanzar, quién resbala, quién gira como una veleta y quién pisa el aire.
return function(G, ES, L)
  local M, R = {}, {}
  local function nota(tipo, e, d) local q = tostring(e.skin or e.sub or e.kind)..(e.npc and ' (figura)' or '')
    local k = tipo..' | '..q; local r = R[k] or {n=0, s=0, en={}}; R[k] = r; r.s = r.s + d
    if not r.en[e] then r.en[e] = true; r.n = r.n + 1; if r.n <= 5 then r.lst = (r.lst or '')..string.format(' %d,%d@%.0f[%s]', e.x+14, e.y+(e.h or 90), G.t, tostring(e.state)) end end end
  local A = {}
  function A.paso(dt)
    local cam, W = G.cam, G.W or 1280
    local function mira(e)
      if e.hidden or e.gone or (e.a or 1) < 0.1 then M[e] = nil; return end
      if e.x < cam.x-10 or e.x > cam.x+W or e.y < cam.y-90 or e.y > cam.y+(G.H or 720) then M[e] = nil; return end
      local m = M[e]; if not m then M[e] = {x=e.x, x0=e.x, f=e.face, ph=e.runPh or 0, quieto=0, tread=0, slide=0, flips={}, air=0}; return end
      local v = (e.x-m.x)/dt; local dph = ((e.runPh or 0)-m.ph)
      local vivo = e.state ~= 'dead' and e.state ~= 'hurt' and e.state ~= 'stun' and e.state ~= 'strike' and e.state ~= 'lock' and e.state ~= 'slump' and e.state ~= 'kneel'
      if vivo then
        if math.abs(e.x-m.x0) < 6 then m.quieto = m.quieto + dt; if m.quieto > 5 then nota('1 quieto', e, dt) end else m.quieto = 0; m.x0 = e.x end
        if math.abs(e.vx or 0) > 30 and math.abs(v) < 5 and e.ground then m.tread = m.tread + dt; if m.tread > 0.25 then nota('2 corre sin avanzar', e, dt) end else m.tread = 0 end
        local anim = math.abs(dph)/dt*math.min(27, 8+math.abs(v)*0.0442)
        if math.abs(v) > 30 and math.abs(v) < 1500 and e.ground and (anim < math.abs(v)*0.75 or anim > math.abs(v)*1.35) then m.slide = m.slide + dt; if m.slide > 0.2 then nota('3 resbala', e, dt) end else m.slide = 0 end
        if e.face ~= m.f then m.flips[#m.flips+1] = G.t; if #m.flips > 4 and G.t - m.flips[#m.flips-4] < 1.5 then nota('4 veleta', e, 1); m.flips = {} end end
        if e.ground then local cx, fy = e.x+(e.w or 28)/2, e.y+(e.h or 90); local ok
          for _, s in ipairs(L.solids) do if not s.gone and cx >= s.x-16 and cx <= s.x+s.w+16 and math.abs(s.y-fy) < 8 then ok = true; break end end
          if ok then m.air = 0 else m.air = m.air + dt; if m.air > 0.3 then nota('5 pisa el aire', e, dt) end end end
      end
      m.x, m.f, m.ph = e.x, e.face, e.runPh or 0
    end
    for _, e in ipairs(G.enemies) do mira(e) end
    for _, n in ipairs(ES.npcs or {}) do mira(n) end
  end
  function A.fin() local t = {}; for k in pairs(R) do t[#t+1] = k end; table.sort(t)
    for _, k in ipairs(t) do local r = R[k]; print(string.format('  AUD %s: %d, %.1f s:%s', k, r.n, r.s, r.lst)) end end
  return A
end
