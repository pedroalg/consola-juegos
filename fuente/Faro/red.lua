-- Dobles entre dos consolas. La anfitriona lleva la partida y manda cómo está; la otra pide lo que quiere hacer.
-- Como no hay prisa (es un puzle), todo va por el envío seguro salvo el cursor.
local hay, red = pcall(require, "consola.red")
if not hay then red = nil end

local R = { quiero = false, otro = false, cursor = nil }
local J, A
local sesion, latido, espera, ultimo = nil, 0, 0, nil

function R.conecta(juego, app) J, A = juego, app end
function R.hay() return red ~= nil end
function R.listo() if not red then return false, "sin red" end return red.listo() end
function R.manda() return red and red.anfitrion() end
function R.yo() return R.manda() and 1 or 2 end
function R.activa() return R.quiero and R.otro and R.listo() and true or false end
function R.nombre() return red and red.nombre() or "la otra consola" end

function R.motivo()
  if not red then return "Hace falta la Consola en un iPhone o iPad" end
  if red.estado() == "reconectando" then return "Se ha cortado. Reconectando…" end
  local ok, m = red.listo()
  if ok then
    if R.otro then return R.nombre() .. " te espera" end
    return "Conectada con " .. R.nombre()
  end
  return ({ ["sin conexion"] = "Conéctalas antes desde los cartuchos", ["fuera"] = "Falta que la otra abra Faro",
    ["otro juego"] = "La otra está en otro juego", ["otra version"] = "Actualiza Faro en las dos" })[m] or ""
end

local function presencia() red.enviar { t = "quiero", si = R.quiero } end

function R.pon(si)
  R.quiero = si
  if R.listo() then presencia() end
  if si and R.activa() and R.manda() then R.estado() end
end

function R.estado()
  if not (R.activa() and R.manda()) then return end
  local e = { t = "estado", p = A.pantalla() }
  if e.p == "juego" then e.f = J.foto() end
  red.enviar(e)
end

-- Acciones de quien juega aquí. Devuelve true si la hace la otra consola.
function R.pide(q, a)
  if R.activa() and not R.manda() then red.enviar { t = "pide", q = q, a = a }; return true end
end

function R.senala(i) if R.activa() then red.enviar { t = "senal", i = i } end end

local function recibe(m)
  if type(m) ~= "table" then return end
  if m.t == "quiero" then
    local antes = R.otro
    R.otro = m.si == true
    if R.otro and not antes then A.llega(); R.estado() end
    if antes and not R.otro then R.cursor = nil; A.seva() end
  elseif not R.quiero then return
  elseif m.t == "estado" and not R.manda() then
    if m.p == "mapa" then A.ve("mapa")
    elseif m.p == "juego" and type(m.f) == "table" then J.pon(m.f); A.ve("juego") end
  elseif m.t == "pide" and R.manda() then A.haz(m.q, tonumber(m.a), 2)
  elseif m.t == "senal" and A.pantalla() == "juego" and J.n.piezas[tonumber(m.i) or 0] then J.senala(m.i)
  elseif m.t == "cur" then R.cursor = tonumber(m.i) end
end

function R.actualiza(dt)
  if not red then return end
  local listo = red.listo()
  if not listo then
    if R.otro then R.otro, R.cursor = false, nil; if R.quiero then A.corte() end end
    sesion = nil
    return
  end
  if red.sesion() ~= sesion then sesion, latido, R.otro = red.sesion(), 0, false end
  for m in red.mensajes() do recibe(m) end
  latido = latido - dt
  if latido <= 0 then latido = 2; presencia(); R.estado() end -- repetido por si alguna acababa de abrir el juego
  espera = espera - dt
  if espera <= 0 and R.activa() and A.pantalla() == "juego" then
    espera = .1
    local i = A.cursor() or 0
    red.enviarRapido { t = "cur", i = i }
  end
end

return R
