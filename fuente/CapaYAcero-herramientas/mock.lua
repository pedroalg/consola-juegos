-- LÖVE simulado para probar sin pantalla: valida que los argumentos numéricos no sean NaN ni nil.
local keysDown = {}
local function check(name, ...)
  for i = 1, select('#', ...) do
    local v = select(i, ...)
    if v == nil then error('nil en '..name..' arg '..i, 3) end
    if type(v) == 'number' and v ~= v then error('NaN en '..name..' arg '..i, 3) end
    if type(v) == 'table' then for k, q in ipairs(v) do if type(q) ~= 'number' or q ~= q then error('tabla mala en '..name, 3) end end end
  end
end
local obj = setmetatable({}, {__index=function(t, k) return function(self, ...) if k ~= 'setVertices' then check('obj:'..k, ...) end if k == 'getWidth' or k == 'getHeight' then return 100 end if k == 'getDimensions' then return 100, 100 end if k == 'isPlaying' then return false end if k == 'getWrap' then return 100, {'a', 'b'} end if k == 'clone' then return t end return 0 end end})
local known = {setColor=1,rectangle=1,circle=1,ellipse=1,polygon=1,line=1,arc=1,push=1,pop=1,translate=1,scale=1,rotate=1,setLineWidth=1,setLineJoin=1,
  setBlendMode=1,draw=1,printf=1,setFont=1,newFont=1,newImage=1,newQuad=1,newShader=1,setShader=1,newMesh=1,getDimensions=1,print=1,newCanvas=1,setCanvas=1,clear=1,origin=1,shear=1,transformPoint=1,getScissor=1,setScissor=1,intersectScissor=1}
local lg = setmetatable({}, {__index=function(_, k)
  if not known[k] then error('love.graphics.'..k..' no existe en el mock', 2) end
  if k == 'transformPoint' then return function(x, y) return x, y end end
  if k == 'getScissor' or k == 'setScissor' or k == 'intersectScissor' then return function() end end
  return function(...)
    if k ~= 'setShader' and k ~= 'newMesh' then check('lg.'..k, ...) end
    if k == 'getDimensions' then return MOCKW or 1280, MOCKH or 720 end
    if k == 'polygon' then local n = select('#', ...)-1; if n < 6 or n % 2 ~= 0 then error('polygon con '..n..' coords', 2) end end
    if k == 'line' then local a = ...; local n = type(a) == 'table' and #a or select('#', ...); if n < 4 or n % 2 ~= 0 then error('line con '..n..' coords', 2) end end
    if k == 'arc' then local m, ty = ...; if ty ~= 'pie' and ty ~= 'open' and ty ~= 'closed' then error('arc tipo', 2) end end
    if k == 'setColor' then local a = ...; if type(a) == 'table' and #a < 3 then error('color', 2) end end
    return obj
  end end})
love = {graphics=lg,
  system={getOS=function() return MOCKOS or 'OS X' end},
  keyboard={isDown=function(k) return keysDown[k] or false end},
  joystick={getJoysticks=function() return {} end},
  window={getSafeArea=function() return 0, 0, MOCKW or 1280, MOCKH or 720 end, setFullscreen=function() end, getFullscreen=function() return false end},
  image={newImageData=function(w, h) return {setPixel=function(self, x, y, r, g, b, a) check('setPixel', x, y, r, g, b, a); assert(x >= 0 and x < w and y >= 0 and y < h) end} end},
  sound={newSoundData=function(n) local c = 0; local d = {n=n}; SOUNDS = SOUNDS or {}; SOUNDS[#SOUNDS+1] = d; return {setSample=function(self, i, v) check('setSample', i, v); assert(i >= 0 and i < n and v >= -1 and v <= 1); d[i+1] = v; c = c + math.abs(v); SAMPLESUM = c end} end},
  audio={newSource=function() return obj end},
  filesystem={write=function() end, read=function() return nil end},
}
KEYS = keysDown
