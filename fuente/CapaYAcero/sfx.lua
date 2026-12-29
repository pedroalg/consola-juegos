-- Sonido: efectos, ambiente y música de cada acto. Los .ogg de snd/ los prepara CapaYAcero-herramientas/sonidos.py.
local S = {on=false, src={}, muted=false, songs={}, ambs={}}

-- cuántas tomas hay de cada efecto (snd/clang1.ogg, clang2.ogg...): se alternan para que no suene siempre igual
local TOMAS = {
  clang=4, swish=4, dash=4, jump=4, hit=4, hurt=4, land=2, step=2, thud=2, block=2, lever=2, crumble=2, twang=2,
  thunder=2, splash=2, wind=2, coin=1, check=1, fanfare=1, gate=1, rope=1, bell=1, rewind=1,
  -- voces (2.13): murmullos de Montiel, la Urraca, Bracamonte e Ibarra, y gritos de los guardias
  vm=4, vu=4, vb=3, vi=2, vg_go=2, vg_alto=1, vg_wave=1, vg_yield=1,
  -- gritos con frase (2.16): el capitán y la Urraca; los de los guardias se añaden abajo, una tanda por voz
  vmk_start=1, vmk_hit=2, vmk_kill=2, vmk_parry=1, vmk_hurt=4, vuk_here=3, vuk_warn=2, vuk_cheer=3, vfu_fin=3, vfm_fin=3, vdu_d=7, vdi_d=3, vdm_d=2, vdb_d=9,
  -- capítulo 2 (2.24): Vela, la Urraca, Montiel, Blas, Gil y los gritos de los matones
  vcv_d=7, vcu_d=12, vcm_d=4, vcb_d=6, vcg_d=6, vt_alert=3, vt_atk=2, vt_die=2,
  -- capítulo 3 (2.26): la Urraca, Montiel, el pintor, Inés y Vogel
  vku_d=7, vkm_d=3, vkp_d=2, vki_d=2, vkv_d=3,
  -- capítulo 4 (2.30): la Urraca, Montiel, Luján y el espadero; los gritos de los alumnos se añaden abajo, una tanda por voz
  vtu_d=7, vtm_d=3, vtl_d=10, vte_d=1,
  vqu_d=10, vqm_d=2, vqs_d=8, vru_d=7, vre_d=2, vrv_d=2, vrn_d=2, vrm_d=2, vrb_d=1,
  vjm_d=5, vjb_d=2, vjc_d=3, vjp_d=2, vjl_d=2, vjg_d=2, vju_d=2, vjr_d=1,
  -- capítulos 9 a 12 (2.68): Montiel, Nuño, la Urraca, la Serrana, Bernabé, Vela, Vogel, Lesage, el marqués, Bracamonte, el guarda, soldados, el correo y la vendedora
  wm_d=20, wn_d=18, wu_d=18, ws_d=3, wb_d=8, wv_d=6, wo_d=8, wl_d=5, wf_d=7, wr_d=4, wg_d=2, wt_d=3, wi_d=2, wc_d=1, we_d=1,
  -- epílogo (2.69)
  xm_d=6, xu_d=5, xr_d=3, xb_d=1, xg_d=1, xs_d=1,
  alud=1, hacha=2, ariete=1, soplo=1, metal=1,
  -- el corral de comedias (2.74)
  yca_d=7, ycm_d=5, ycu_d=14, ycg_d=2, ycw_d=2, ycp_d=3, aplauso=1,
  vsm_d=7, vsn_d=5, vsu_d=2, vse_d=1, vsa_d=1, vsc_d=1,
}
for v = 1, 3 do
  for kind, n in pairs{alert=2, atk=2, die=1} do TOMAS['va'..v..'_'..kind] = n; TOMAS['vb'..v..'_'..kind] = n; TOMAS['vw'..v..'_'..kind] = n end
  for kind, n in pairs{alert=3, atk=3, wave=1, yield=1, die=2} do TOMAS['vg'..v..'_'..kind] = n end
end

function S.init()
  if not love.audio then return end
  S.on = pcall(function()
    for name, n in pairs(TOMAS) do
      local t = {last=0}
      for i = 1, n do t[i] = love.audio.newSource('snd/'..name..i..'.ogg', 'static') end
      S.src[name] = t
    end
  end)
end

-- devuelve la fuente, por si hay que cortarla antes de que acabe
function S.play(name, vol, pitch)
  if not S.on or S.muted then return end
  local t = S.src[name]
  if not t then return end
  local i = math.random(#t)
  if i == t.last then i = i % #t + 1 end
  t.last = i
  local c = t[i]:clone()
  c:setVolume(vol or 1); c:setPitch(pitch or 1)
  c:play()
  return c
end

-- las voces van por un solo canal para que no se pisen: los gritos sueltos esperan (voiceBusy) y las frases de la historia cortan lo que suene
function S.voiceBusy() return S.vsrc ~= nil and S.vsrc:isPlaying() end
function S.voiceStop() if S.vsrc then S.vsrc:stop(); S.vsrc = nil end end
function S.voiceSet(src) if src then S.vsrc = src end return src end

-- una toma concreta (para que la voz diga lo mismo que el globo)
function S.take(name, i, vol, pitch)
  if not S.on or S.muted then return end
  local t = S.src[name]
  if not (t and t[i]) then return end
  local c = t[i]:clone()
  c:setVolume(vol or 1); c:setPitch(pitch or 1)
  c:play()
  return c
end

-- música y ambiente del acto: se abren la primera vez y se guardan
local function loop(cache, file, vol)
  if not cache[file] then
    local src = love.audio.newSource('snd/'..file..'.ogg', 'stream')
    src:setLooping(true); src:setVolume(vol)
    cache[file] = src
  end
  return cache[file]
end
function S.setScene(song, amb)
  if not S.on then return end
  S.scene = (song or '')..'/'..(amb or '')
  if S.music then S.music:stop() end
  if S.amb then S.amb:stop() end
  S.music = song and loop(S.songs, 'mus_'..song, 0.5)
  S.amb = amb and loop(S.ambs, 'amb_'..amb, 0.25)
end

function S.setMusic(playing)
  if not S.on then return end
  for _, src in ipairs{S.music or false, S.amb or false} do
    if src then
      if playing and not S.muted then
        if not src:isPlaying() then src:play() end
      else
        src:pause()
      end
    end
  end
end

function S.toggleMute()
  S.muted = not S.muted
  if S.muted then S.setMusic(false) end
end

return S
