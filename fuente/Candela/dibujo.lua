-- Dibujo en 3D: ciudad, coches, gente, sombras, mar, frenazos y polvo. Derivado del de Polvareda.
local Q, M, G = require 'ciudad', require 'coches', require 'gente'
local lg = love.graphics
local sin, cos, floor, min, max, sqrt, pi, tan, abs, exp = math.sin, math.cos, math.floor, math.min, math.max, math.sqrt, math.pi, math.tan, math.abs, math.exp
local rnd = love.math.random
local Mu = {cam = {x = 0, y = 0, z = 0, rumbo = -pi / 2, incl = math.rad(58), dist = 70}, zoom = 5, modo = 1, calidad = 3, llamadas = 0}
local cam = Mu.cam
local P = Q.d
local FOV, NEAR, FAR = math.rad(34), 5, 330
local RS = 1024

local F_CIU = {{'VertexPosition', 'float', 3}, {'Normal', 'byte', 4}, {'VertexColor', 'byte', 4}, {'VertexTexCoord', 'float', 2}}
local F_OBJ = {{'VertexPosition', 'float', 3}, {'Normal', 'byte', 4}, {'VertexColor', 'byte', 4}, {'Mat', 'byte', 4}, {'VertexTexCoord', 'float', 2}}

local LUZ = [[
  uniform vec3 cSol; uniform vec3 cSuelo; uniform vec3 cCielo; uniform vec3 sol; uniform highp vec3 ojo;
  uniform vec3 cFarola; uniform vec4 bruma; uniform highp float lejos; uniform sampler2D tNubes; uniform highp vec4 nube;
  // sombra de las nubes que pasan
  float claro(highp vec2 p) { return 1.0 - nube.w * smoothstep(0.42, 0.86, texture2D(tNubes, p * nube.z + nube.xy).r); }
  // bruma: lo que está más lejos que el jugador se va fundiendo con el aire
  vec3 aire(vec3 c, highp vec3 p) { highp float d = max(length(p - ojo) - lejos, 0.0); return mix(c, bruma.rgb, bruma.a * (1.0 - exp(-d * 0.016))); }
  vec3 cielo(float nz) { return mix(cSuelo, cCielo, nz * 0.5 + 0.5); }
  vec3 revela(vec3 c) { c = c * 1.10; c = c / (1.0 + max(c - 0.65, vec3(0.0)) * 0.55); return sqrt(clamp(c, 0.0, 1.0)); }
]]
local V_CIU = [[
  varying highp vec3 vP; varying mediump vec4 vN;
  #ifdef VERTEX
  uniform highp mat4 vp;
  attribute vec4 Normal;
  vec4 position(mat4 tp, vec4 v) { vP = v.xyz; vN = vec4(Normal.xyz * 2.0 - 1.0, Normal.w); return vp * vec4(v.xyz, 1.0); }
  #endif
]]
local SUELO = V_CIU .. [[
  #ifdef PIXEL
  uniform sampler2D tLuz; uniform sampler2D tSombra; uniform sampler2D tGrano; uniform highp vec4 rLuz; uniform highp vec4 zs;
  ]] .. LUZ .. [[
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) {
    vec4 t4 = texture2D(tx, tc);
    vec3 a = t4.rgb * col.rgb;
    a *= 0.90 + 0.20 * texture2D(tGrano, vP.xy * 0.017).r;
    a *= a;
    vec3 l = texture2D(tLuz, (vP.xy - rLuz.xy) * rLuz.zw).rgb;
    highp vec2 su = (vP.xy - zs.xy) * zs.z + 0.5;
    float s = 1.0, faro = 0.0;
    if (su.x > 0.0 && su.x < 1.0 && su.y > 0.0 && su.y < 1.0) {
      float e = 0.0009;
      vec2 s0 = texture2D(tSombra, su + vec2(e, e)).rg; faro = s0.g;
      s = 1.0 - 0.25 * (s0.r + texture2D(tSombra, su + vec2(-e, e)).r + texture2D(tSombra, su + vec2(e, -e)).r + texture2D(tSombra, su + vec2(-e, -e)).r);
    }
    vec3 n = normalize(vN.xyz);
    vec3 c = a * (cSol * max(dot(n, sol), 0.0) * min(l.r, s) * claro(vP.xy) + cielo(n.z) * l.g * (0.75 + 0.25 * s) + cFarola * (l.b * (0.45 + 0.55 * s) + faro * 1.7));
    return vec4(revela(aire(c, vP)), col.a * t4.a);
  }
  #endif
]]
-- HUECO: abre un agujero suave en lo que queda entre la cámara y el jugador
local CIUDAD = [[
  varying highp vec3 vP; varying mediump vec4 vN; varying mediump float vE;
  #ifdef VERTEX
  uniform highp mat4 vp; uniform float prende; uniform float viento;
  attribute vec4 Normal;
  vec4 position(mat4 tp, vec4 v) {
    vP = v.xyz; vN = vec4(Normal.xyz * 2.0 - 1.0, Normal.w);
    // a u se le suma dos veces el turno de encendido de cada ventana
    float k = floor(max(VertexTexCoord.x, 0.0) * 0.5);
    vE = k < prende ? 1.0 - 0.06 * k : 0.0;
    VaryingTexCoord.x = VertexTexCoord.x - 2.0 * k;
  #ifdef HOJA
    // las hojas se mecen, más cuanto más altas
    vP.xy += vec2(sin(viento * 1.7 + v.x * 0.9 + v.z), sin(viento * 1.3 + v.y * 1.1)) * 0.012 * max(v.z - 1.0, 0.0);
  #endif
    return vp * vec4(vP, 1.0);
  }
  #endif
  #ifdef PIXEL
  uniform sampler2D tLuces; uniform float noche; uniform sampler2D tLuz; uniform highp vec4 rLuz;
  #ifdef HUECO
  uniform highp vec4 eje; uniform float abre;
  #endif
  #ifdef HOJA
  uniform float brillo;
  #endif
  ]] .. LUZ .. [[
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) {
  #ifdef HUECO
    highp vec3 q = vP - ojo;
    highp float t = dot(q, eje.xyz);
    float d = length(q - eje.xyz * t) / abre;
    float falta = clamp((d - 0.72) / 0.28, 0.0, 1.0);
    vec2 b = floor(mod(sc, 4.0));
    float tr = fract((b.x * 5.0 + b.y * 11.0 + b.x * b.y * 2.0) / 16.0 + 0.03);
    if (t < eje.w && vP.z > 0.2 && falta <= tr) discard;
  #endif
    vec3 a = col.rgb;
  #ifdef HOJA
    vec4 th = texture2D(tx, tc);
    if (th.a < 0.42) discard;
    a *= th.rgb * 1.4;
  #else
    if (tc.x > -0.5) { vec4 t4 = texture2D(tx, tc); a = t4.rgb * mix(vec3(1.0), col.rgb, t4.a); }
  #endif
    a *= a;
    vec3 n = normalize(vN.xyz);
  #ifdef HOJA
    float da = 0.18 + 0.82 * max(dot(n, sol), 0.0);
  #else
    float da = max(dot(n, sol), 0.0);
  #endif
    vec3 c = a * (cSol * da * smoothstep(0.25, 0.75, col.a) * claro(vP.xy) + cielo(n.z) * vN.w);
    if (noche > 0.01) {
      if (vP.z < 9.0) c += a * cFarola * texture2D(tLuz, (vP.xy + n.xy * 1.2 - rLuz.xy) * rLuz.zw).b * (0.75 - 0.35 * n.z) * (1.0 - smoothstep(3.0, 9.0, vP.z));
  #ifndef HOJA
      if (tc.x > -0.5) { vec3 e = texture2D(tLuces, tc).rgb; c += e * e * vE * noche * 1.7; }
  #else
      c += a * vec3(1.0, 0.80, 0.52) * brillo * noche;      // los monumentos, iluminados de noche
  #endif
    }
    return vec4(revela(aire(c, vP)), 1.0);
  }
  #endif
]]
-- movimiento de las piezas: ruedas de los coches (tipo 1) y brazos y piernas (tipo 2)
local MUEVE = [[
  uniform highp mat4 modelo; uniform float tipo; uniform vec4 pose; uniform vec4 pose2;
  void gira(inout vec3 p, inout vec3 n, float z0, float a) {
    float c = cos(a), s = sin(a);
    float z = p.z - z0; p = vec3(p.x * c - z * s, p.y, z0 + z * c + p.x * s); n = vec3(n.x * c - n.z * s, n.y, n.z * c + n.x * s);
  }
#ifdef PIEL
  // personas: cada vértice lleva hasta cuatro huesos (Mat) y sus pesos (VertexColor); hueso[] trae 3 filas por hueso
  uniform vec4 hueso[69]; uniform float talla;
  void anima(inout vec3 p, inout vec3 n, float pieza) {
    vec4 w = VertexColor, a = vec4(0.0), b = vec4(0.0), c = vec4(0.0);
    for (int k = 0; k < 4; k++) { int i = int(Mat[k] * 255.0 + 0.5) * 3; a += hueso[i] * w[k]; b += hueso[i + 1] * w[k]; c += hueso[i + 2] * w[k]; }
    a.w *= talla; b.w *= talla; c.w *= talla;
    vec4 q = vec4(p, 1.0);
    p = vec3(dot(a, q), dot(b, q), dot(c, q)); n = vec3(dot(a.xyz, n), dot(b.xyz, n), dot(c.xyz, n));
  }
#else
  void anima(inout vec3 p, inout vec3 n, float pieza) {
    if (tipo > 2.5) p.z += abs(p.y) * (pose.x + 0.35 * pose.x * abs(p.y));      // gaviota: aletea
    else if (tipo > 1.5) {
      float f = pose.x, am = pose.y;
      if (pieza > 0.55 && pieza < 0.9) {
        float s = pieza > 0.7 ? 1.0 : -1.0;
        float t = sin(f) * s, sube = max(0.0, cos(f) * s);
        if (p.z < 0.47) gira(p, n, 0.47, -(am * (0.35 + 1.25 * sube) * (0.8 + 0.5 * pose.z)));
        gira(p, n, 0.90, am * t * 0.95 + pose.z * sube * 0.25);
      } else if (pieza < 0.55) {
        float s = pieza > 0.4 ? -1.0 : 1.0;
        float t = sin(f) * s;
        if (p.z < 1.15) gira(p, n, 1.15, 0.18 + 1.25 * pose.z + 0.25 * am);
        gira(p, n, 1.42, am * t * 0.85 + pose.w * 2.7);
      }
      if (p.z > 0.9) gira(p, n, 0.9, -(0.05 + 0.24 * pose.z) * am);      // el cuerpo se echa adelante al correr
      p.z += (abs(cos(f)) - 0.6) * (0.06 + 0.05 * pose.z) * am;
    } else if (tipo > 0.5 && pieza < 0.9) {
      vec2 e = vec2(pose.y, p.y > 0.0 ? pose.z : -pose.z);
      vec2 q = p.xy - e; float c = cos(pose.x), s = sin(pose.x);
      p.xy = e + vec2(q.x * c - q.y * s, q.x * s + q.y * c); n.xy = vec2(n.x * c - n.y * s, n.x * s + n.y * c);
    }
  }
#endif
]]
local OBJETO = [[
  varying highp vec3 vP; varying mediump vec4 vN; varying mediump vec4 vM;
  #ifdef VERTEX
  uniform highp mat4 vp;
  attribute vec4 Normal; attribute vec4 Mat;
  ]] .. MUEVE .. [[
  vec4 position(mat4 tp, vec4 v) {
    vec3 p = v.xyz, n = Normal.xyz * 2.0 - 1.0;
    anima(p, n, VertexColor.a);
    highp vec4 q = modelo * vec4(p, 1.0);
    vN = vec4((modelo * vec4(n, 0.0)).xyz, Normal.w); vM = Mat; vP = q.xyz;
    return vp * q;
  }
  #endif
  #ifdef PIXEL
  uniform vec3 c1; uniform vec3 c2; uniform vec3 c3; uniform vec3 c4; uniform float persona; uniform float destello;
  uniform sampler2D tLuz; uniform highp vec4 rLuz; uniform sampler2D tSombra; uniform highp vec4 zs; uniform float noche; uniform float faros; uniform sampler2D tReflejo; uniform sampler2D tMascara;
  ]] .. LUZ .. [[
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) {
  #ifdef ROPA
    // la lámina va en gris donde manda el color de cada uno; la máscara dice dónde: camisa, pantalón, piel y pelo
    vec4 vm = texture2D(tMascara, tc);
    vec3 a = min(texture2D(tx, tc).rgb * 1.25, vec3(1.0)) * mix(vec3(1.0), c1, vm.r) * mix(vec3(1.0), c2, vm.g) * mix(vec3(1.0), c3, vm.b) * mix(vec3(1.0), c4, vm.a);
  #else
    vec3 a = col.rgb * mix(vec3(1.0), c1, vM.r) * mix(vec3(1.0), c2, vM.g);
  #ifdef COSA
    if (tc.x > -0.5) { vec4 t4 = texture2D(tx, tc); if (t4.a < 0.42) discard; a *= t4.rgb; }
  #endif
  #endif
    a *= a;
    vec3 n = normalize(vN.xyz), v = normalize(vec3(ojo - vP));
  #ifdef COSA
    if (tc.y > 0.25 || tc.x < -0.5)                          // las hojas no se giran: su luz es la de la mata entera
  #endif
    if (dot(n, v) < 0.0) n = -n;
    vec2 lu = texture2D(tLuz, (vP.xy - rLuz.xy) * rLuz.zw).rb;
    float som = (vP.z > 9.0 ? 1.0 : smoothstep(0.15, 0.85, lu.r)) * claro(vP.xy);
    vec3 c = a * (cSol * max(dot(n, sol), 0.0) * som + cielo(n.z) * vN.w);
    if (noche > 0.01 && vP.z < 9.0) {
      highp vec2 su = (vP.xy - zs.xy) * zs.z + 0.5;
      float f = (su.x > 0.0 && su.x < 1.0 && su.y > 0.0 && su.y < 1.0) ? texture2D(tSombra, su).g : 0.0;
      c += a * cFarola * (lu.y * (0.45 + 0.55 * max(n.z, 0.0)) + f * 0.9 * (1.0 - 0.6 * max(n.z, 0.0)) * (1.0 - smoothstep(0.7, 1.8, vP.z)));
    }
    if (persona < 0.5) {
      float fr = pow(1.0 - max(dot(n, v), 0.0), 3.0);
      c += vM.b * (cSol * 0.45 * pow(max(dot(n, normalize(v + sol)), 0.0), 50.0) * som);
      // lo que se refleja en la chapa y en los cristales: la calle vista desde el suelo, hacia arriba
      vec3 r = reflect(-v, n);
      vec2 q = r.xy / (1.0 + max(r.z, 0.0)); q *= 0.94 / max(1.0, length(q) * 1.04);
      vec3 e = texture2D(tReflejo, 0.5 + 0.5 * q).rgb;
      c += vM.b * e * e * (cCielo * 0.9 + cSol * 0.28) * (0.24 + 0.75 * fr) * smoothstep(-0.55, 0.15, r.z) * (0.45 + 0.55 * som);
      if (noche > 0.01) c += vM.b * cFarola * lu.y * (0.10 + 0.6 * fr);
      c += a * vM.a * (0.9 + destello * step(vM.a, 0.4) + faros * 2.2);
    } else { float fr = 1.0 - max(dot(n, v), 0.0); c += a * fr * fr * 0.35 * cCielo * 1.6; }
    return vec4(revela(aire(c, vP)), 1.0);
  }
  #endif
]]
local SOMBRA = [[
  #ifdef VERTEX
  uniform highp vec4 zv; uniform highp vec2 suelo;
  attribute vec4 Normal; attribute vec4 Mat;
  ]] .. MUEVE .. [[
  vec4 position(mat4 tp, vec4 v) {
    vec3 n = Normal.xyz, p = v.xyz;
    anima(p, n, VertexColor.a);
    highp vec4 q = modelo * vec4(p, 1.0);
    highp vec2 r = (q.xy + zv.zw * max(0.0, q.z - suelo.x) - zv.xy) * suelo.y * 2.0;
    return vec4(r.x, r.y, 0.0, 1.0);
  }
  #endif
  #ifdef PIXEL
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) { return vec4(0.95, 0.0, 0.0, 1.0); }
  #endif
]]
local MAR = V_CIU .. [[
  #ifdef PIXEL
  uniform sampler2D tOndas; uniform highp float t; uniform float playa; uniform highp float costa; uniform sampler2D tSombra;
  ]] .. LUZ .. [[
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) {
    vec2 o1 = texture2D(tOndas, vP.xy * 0.06 + vec2(t * 0.012, t * 0.017)).rg - 0.5;
    vec2 o2 = texture2D(tOndas, vP.yx * 0.11 + vec2(-t * 0.021, t * 0.014)).rg - 0.5;
    vec3 n = normalize(vec3((o1 + o2) * 0.22, 1.0));
    vec3 v = normalize(vec3(ojo - vP));
    float arena = smoothstep(playa - 1.0, playa + 1.0, vP.x);
    float fondo = mix(0.75, clamp((vP.y - costa - 15.0) / 26.0, 0.0, 1.0), arena);
    vec3 c = mix(vec3(0.17, 0.50, 0.50), vec3(0.02, 0.17, 0.29), sqrt(fondo));
    c *= 0.85 + (o1.x + o2.y) * 0.9;
    float fr = 0.05 + 0.6 * pow(1.0 - max(dot(n, v), 0.0), 3.0);
    vec3 dia = min((cSol + cCielo * 1.4) * vec3(0.48, 0.52, 0.52), vec3(1.15)); c *= dia;
    c = mix(c, cCielo * 1.1, fr) + cSol * pow(max(dot(n, normalize(v + sol)), 0.0), 90.0) * 0.8;
    float ola = vP.y - costa - 16.6 - sin(t * 0.7 + vP.x * 0.05) * 0.8 - (o1.x + o2.x) * 3.0;
    float esp = (1.0 - smoothstep(0.0, 0.9, abs(ola))) * 0.8 + (1.0 - smoothstep(0.0, 0.5, abs(ola - 3.2 - sin(t * 0.5) * 0.6))) * 0.35;
    c = mix(c, vec3(0.92, 0.96, 0.95) * dia, clamp(esp * arena, 0.0, 1.0));
    return vec4(revela(aire(c, vP)), 1.0);
  }
  #endif
]]
local ACABADO = [[
  uniform vec2 inv; uniform sampler2D tBrillo; uniform float brillo; uniform vec3 tono;
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) {
    vec3 c = Texel(tx, tc).rgb;
    vec2 q = sc * inv - 0.5;
    if (brillo > 0.0) { vec3 b = Texel(tBrillo, tc).rgb * brillo; c = c + b * (1.0 - c * 0.6); }
    c *= tono;
    c = mix(c, c * c * (3.0 - 2.0 * c), 0.30);
    c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.12);
    c *= 1.0 - dot(q, q) * 0.36;
    return vec4(c, 1.0);
  }
]]
-- resplandor: primero se queda con lo que brilla y se reduce; después se difumina en dos pasadas
local CRIBA = [[
  uniform float corte;
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) { vec3 c = Texel(tx, tc).rgb; float m = max(c.r, max(c.g, c.b)); return vec4(c * smoothstep(corte, 1.0, m), 1.0); }
]]
local DIFUMINA = [[
  uniform vec2 d;
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) {
    vec3 c = Texel(tx, tc).rgb * 0.227;
    c += (Texel(tx, tc + d * 1.385).rgb + Texel(tx, tc - d * 1.385).rgb) * 0.316;
    c += (Texel(tx, tc + d * 3.231).rgb + Texel(tx, tc - d * 3.231).rgb) * 0.0705;
    return vec4(c, 1.0);
  }
]]
-- halos de farolas y faros: cuadros que miran a la cámara (Normal.x = tamaño, uv = esquina)
local HALO = [[
  varying mediump vec2 vQ;
  #ifdef VERTEX
  uniform highp mat4 vp; uniform highp mat4 modelo; uniform highp vec3 der; uniform highp vec3 arr; uniform float fuerza;
  attribute vec4 Normal;
  vec4 position(mat4 tp, vec4 v) {
    highp vec4 q = modelo * vec4(v.xyz, 1.0);
    vQ = VertexTexCoord.xy; VaryingColor = VertexColor * fuerza;
    q.xyz += (der * vQ.x + arr * vQ.y) * Normal.x * 10.0;
    return vp * q;
  }
  #endif
  #ifdef PIXEL
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) { float r = max(0.0, 1.0 - length(vQ)); return vec4(col.rgb * r * r * (0.5 + 1.5 * r * r * r), 1.0); }
  #endif
]]
-- luz de los faros en el suelo, dentro del lienzo de las sombras (canal verde)
local HAZ = [[
  #ifdef VERTEX
  uniform highp vec4 zv; uniform highp vec2 suelo; uniform highp mat4 modelo;
  vec4 position(mat4 tp, vec4 v) { highp vec4 q = modelo * vec4(v.xy, 0.0, 1.0); return vec4((q.xy - zv.xy) * suelo.y * 2.0, 0.0, 1.0); }
  #endif
  #ifdef PIXEL
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) {
    float x = tc.x, y = abs(tc.y);
    float l = smoothstep(0.0, 0.08, x) * (1.0 - x) * (1.0 - x) * (1.0 - y * y) * (1.0 - y * y) * 0.8;
    return vec4(0.0, l, 0.0, 1.0);
  }
  #endif
]]
Mu.SHADERS = {SUELO, CIUDAD, '#define HUECO\n' .. CIUDAD, '#define HOJA\n' .. CIUDAD, '#define HOJA\n#define HUECO\n' .. CIUDAD, OBJETO, '#define ROPA\n' .. OBJETO, '#define COSA\n' .. OBJETO, SOMBRA, MAR, ACABADO, CRIBA, DIFUMINA, HALO, HAZ}

local sSP
local sG, sC, sH, sO, sS, sM, sA, tex, ciudad, suelos, modelos, mar, frenadas, loteP
local sF, sFH, hojas, calcos, sR, sT, letreros, iconos, dentro                 -- hojas (con y sin hueco), ropa de la gente y cosas sueltas
local sB, sD, sL, sZ, halos, haloCoche, haz, gaviota, destelloFaro
local lienzo, fondo, lSombra, blanco, bri1, bri2
local lw, lh, lms = 0, 0, 0
local function malla(f, forma, paso)
  local d = love.filesystem.newFileData('datos/' .. f)
  local m = lg.newMesh(forma, d:getSize() / paso, 'triangles', 'static')
  m:setVertices(d)
  return m
end
local A = require 'aire'

function Mu.carga()
  sG, sC, sH, sO, sS, sM, sA = lg.newShader(SUELO), lg.newShader(CIUDAD), lg.newShader('#define HUECO\n' .. CIUDAD), lg.newShader(OBJETO), lg.newShader(SOMBRA), lg.newShader(MAR), lg.newShader(ACABADO)
  sF, sFH = lg.newShader('#define HOJA\n' .. CIUDAD), lg.newShader('#define HOJA\n#define HUECO\n' .. CIUDAD)
  sR, sT = lg.newShader('#define ROPA\n#define PIEL\n' .. OBJETO), lg.newShader('#define COSA\n' .. OBJETO); sSP = lg.newShader('#define PIEL\n' .. SOMBRA)
  sB, sD, sL, sZ = lg.newShader(CRIBA), lg.newShader(DIFUMINA), lg.newShader(HALO), lg.newShader(HAZ)
  tex = {}
  for n, e in pairs{atlas = 'png', luz = 'png', polvo = 'png', grano = 'png', nubes = 'png', luces = 'jpg', ondas = 'png', asfalto = 'jpg', acera = 'jpg', hierba = 'jpg', arena = 'jpg', plaza = 'jpg', adoquin = 'jpg', paseo = 'jpg', reflejo = 'jpg', hojas = 'png', calcos = 'png', medallon = 'png', gente = 'jpg', mascara = 'png', cosas = 'png'} do
    local i
    if n == 'atlas' then                                  -- el atlas de siempre a la izquierda y las fachadas de Madrid a la derecha
      local d = love.image.newImageData(4096, 4096); local a, f = love.image.newImageData('datos/atlas.png'), love.image.newImageData('datos/fachadas.jpg')
      d:paste(a, 0, 0, 0, 0, 2048, 4096); d:paste(f, 2048, 0, 0, 0, 2048, 4096); a:release(); f:release()
      i = lg.newImage(d, {mipmaps = true}); d:release()
    else i = lg.newImage('datos/' .. n .. '.' .. e, {mipmaps = n ~= 'luz'}) end
    i:setFilter('linear', 'linear', 4)
    if n ~= 'atlas' and n ~= 'luz' and n ~= 'luces' and n ~= 'polvo' and n ~= 'hojas' and n ~= 'calcos' and n ~= 'medallon' and n ~= 'reflejo' and n ~= 'gente' and n ~= 'mascara' and n ~= 'cosas' then i:setWrap('repeat', 'repeat') end
    if n == 'atlas' then i:setMipmapFilter('linear', .4) end
    tex[n] = i
  end
  local id = love.image.newImageData(4, 4); id:mapPixel(function() return 1, 1, 1, 1 end)
  blanco = lg.newImage(id); tex.marcas = blanco
  ciudad = malla('ciudad.bin', F_CIU, 28); ciudad:setTexture(tex.atlas)
  suelos = {}
  for i, n in ipairs{'hierba', 'asfalto', 'adoquin', 'acera', 'plaza', 'paseo', 'arena', 'marcas'} do local m = malla('suelo_' .. n .. '.bin', F_CIU, 28); m:setTexture(tex[n]); suelos[i] = m end
  hojas = malla('hojas.bin', F_CIU, 28); hojas:setTexture(tex.hojas)
  letreros = malla('letreros.bin', F_CIU, 28); local il = lg.newImage('datos/letreros.png', {mipmaps = true}); il:setFilter('linear', 'linear', 4); letreros:setTexture(il)
  iconos = malla('iconos.bin', F_CIU, 28); local ii = lg.newImage('datos/iconos.png', {mipmaps = true}); ii:setFilter('linear', 'linear', 4); iconos:setTexture(ii); dentro = malla('dentro.bin', F_CIU, 28); local id = lg.newImage('datos/dentro.jpg', {mipmaps = true}); id:setFilter('linear', 'linear', 4); dentro:setTexture(id)      -- paredes pintadas de los locales   -- monumentos y estatuas   -- placas de las calles
  calcos = {}
  for i, n in ipairs{'medallon', 'calcos'} do local m = malla('suelo_' .. n .. '.bin', F_CIU, 28); m:setTexture(tex[n]); calcos[i] = m end
  modelos = {}
  for _, m in ipairs(M.MODELOS) do modelos[m.id] = malla('m_' .. m.id .. '.bin', F_OBJ, 32) end
  for _, n in ipairs(G.TODOS) do modelos[n] = malla('m_' .. n .. '.bin', F_OBJ, 32); modelos[n]:setTexture(tex.gente) end
  for _, n in ipairs{'caja', 'cubo', 'maceta', 'maceta2', 'maceta3', 'maceta4', 'mesa', 'fruta', 'fruta2', 'fruta3', 'luz'} do modelos[n] = malla('m_' .. n .. '.bin', F_OBJ, 32); modelos[n]:setTexture(tex.cosas) end
  local v = {}
  for i = 0, floor((P.lim[3] - P.lim[1] + 240) / 60) do   -- el río, en franjas para que el reparto de vértices sea fino
    local x0, x1 = P.lim[1] - 120 + i * 60, P.lim[1] - 60 + i * 60
    local ya, yb = P.costa - 6, P.costa + 56
    for _, p in ipairs{{x0, ya}, {x1, ya}, {x1, yb}, {x0, ya}, {x1, yb}, {x0, yb}} do v[#v + 1] = {p[1], p[2], -.65, .5, .5, 1, 1, 1, 1, 1, 1, 0, 0} end
  end
  mar = lg.newMesh(F_CIU, v, 'triangles', 'static')
  v = {}
  for i = 1, 600 * 6 do v[i] = {0, 0, -5, .5, .5, 1, 1, 0, 0, 0, 0, 0, 0} end
  frenadas = lg.newMesh(F_CIU, v, 'triangles', 'dynamic'); frenadas:setTexture(blanco)
  lSombra = lg.newCanvas(RS, RS, {dpiscale = 1})
  loteP = lg.newSpriteBatch(tex.polvo, 500, 'stream')
  for _, s in ipairs{sG, sC, sH, sF, sFH, sO, sR, sT, sM} do
    s:send('sol', P.sol); if s:hasUniform 'tNubes' then s:send('tNubes', tex.nubes) end
  end
  sO:send('tReflejo', tex.reflejo); sT:send('tReflejo', tex.reflejo); if sR:hasUniform 'tReflejo' then sR:send('tReflejo', tex.reflejo) end; sR:send('tMascara', tex.mascara); sC:send('tLuces', tex.luces); sH:send('tLuces', tex.luces)
  -- halos: uno por farola; y por coche, dos faros blancos y dos pilotos rojos
  local function cuadro(v, x, y, z, r, cr, cg, cb)
    for _, q in ipairs{{-1, -1}, {1, -1}, {1, 1}, {-1, -1}, {1, 1}, {-1, 1}} do v[#v + 1] = {x, y, z, r / 10, 0, 0, 1, cr, cg, cb, 1, q[1], q[2]} end
  end
  v = {}
  for _, f in ipairs(P.focos) do cuadro(v, f[1], f[2], f[3], 1.5, 1, .74, .38) end
  halos = lg.newMesh(F_CIU, v, 'triangles', 'static')
  haloCoche = {}
  for _, m in ipairs(M.MODELOS) do
    v = {}
    for i = -1, 1, 2 do cuadro(v, m.larg + .02, i * m.ye * .80, .70, .75, 1, .93, .72); cuadro(v, -m.larg - .02, i * m.ye * .85, .80, .5, .75, .06, .03) end
    haloCoche[m.id] = lg.newMesh(F_CIU, v, 'triangles', 'static')
  end
  v = {}
  for i = -1, 1, 2 do
    local y, a = i * .55, i * .035
    local function p(x, l) return {x, y + x * a + l * (.7 + x * .30), x / 17, l} end
    for _, q in ipairs{{0, -1}, {17, -1}, {17, 1}, {0, -1}, {17, 1}, {0, 1}} do v[#v + 1] = p(q[1], q[2]) end
  end
  haz = lg.newMesh(v, 'triangles', 'static')
  -- los dos haces del faro del puerto
  v = {}
  for i = -1, 1, 2 do for _, q in ipairs{{1, -1, .16}, {70, -8, 0}, {70, 0, 0}, {1, 0, .30}, {1, -1, .16}, {70, 0, 0}, {1, 1, .16}, {70, 8, 0}, {70, 0, 0}, {1, 0, .30}, {1, 1, .16}, {70, 0, 0}} do v[#v + 1] = {q[1] * i, q[2] * .55, q[1] * -.02, 0, 0, 0, 1, q[3], q[3] * .9, q[3] * .6, 1, 0, 0} end end
  destelloFaro = lg.newMesh(F_CIU, v, 'triangles', 'static')
  -- gaviota: cuerpo y dos alas que se doblan con |y|
  v = {}
  local function tri(a, b, c, k, ga) for _, q in ipairs{a, b, c} do v[#v + 1] = {q[1], q[2], q[3], .5, .5, 1, ga or 1, k, k, k, 1, 0, 0, 0, 0, -1, -1} end end
  for i = -1, 1, 2 do
    tri({.16, 0, .04}, {-.12, 0, .04}, {-.06, .55 * i, .04}, 1); tri({.16, 0, .04}, {-.06, .55 * i, .04}, {.12, .5 * i, .04}, 1)
    tri({.12, .5 * i, .04}, {-.06, .55 * i, .04}, {-.14, 1.02 * i, .04}, .72); tri({-.14, 1.02 * i, .04}, {-.06, .55 * i, .04}, {-.20, 1.22 * i, .04}, .12)
    tri({.46, 0, .06}, {.1, .10 * i, .05}, {-.45, 0, .05}, 1); tri({.46, 0, .03}, {.1, .10 * i, 0}, {-.45, 0, .03}, .7); tri({-.32, 0, .05}, {-.62, .13 * i, .05}, {-.58, 0, .05}, .95)
  end
  tri({.60, 0, .04}, {.44, .04, .05}, {.44, -.04, .05}, .8)
  gaviota = lg.newMesh(F_OBJ, v, 'triangles', 'static')
  local r = {P.luz[1], P.luz[2], 1 / P.luz[3], 1 / P.luz[4]}
  for _, s in ipairs{sG, sO, sR, sT, sC, sH, sF, sFH} do s:send('rLuz', r); s:send('tLuz', tex.luz) end
  sG:send('tGrano', tex.grano); sM:send('tOndas', tex.ondas); sM:send('playa', P.playa); sM:send('costa', P.costa)
  -- cada manzana, con su esfera para saber si se ve; las piezas sueltas (edificios, árboles) van aparte para poder abrirlas
  Mu.bloques = {}
  for k, m in ipairs(P.manzanas) do
    local a, b = 1e9, 0
    local c, d = 1e9, 0
    for _, p in ipairs(m.p) do a, b = min(a, p[1]), max(b, p[1] + p[2]); if p.h then c, d = min(c, p.h[1]), max(d, p.h[1] + p.h[2]) end end
    Mu.bloques[k] = {a = a + 1, n = b - a, ha = c + 1, hn = max(0, d - c), p = m.p, x = (m.r[1] + m.r[3]) / 2, y = (m.r[2] + m.r[4]) / 2, r = sqrt((m.r[3] - m.r[1]) ^ 2 + (m.r[4] - m.r[2]) ^ 2) / 2 + 3, c = m.r, dentro = m.dentro or false}
  end
end

-- Cámara -------------------------------------------------------------------
local vp = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0}
local ex, ey, ez = 0, 0, 0
local Fx, Fy, Fz, Rx, Ry, Ux, Uy, Uz, kx, ky = 0, 0, -1, 1, 0, 0, 0, 0, 1, 1
-- o: a quién sigue; encoche: si va conduciendo
-- vistas: gira con el jugador, inclinación en coche y a pie, metros de ancho en coche y a pie, altura a la que mira
Mu.VISTAS = {{false, 66, 62, 62, 34, .8}, {true, 30, 34, 24, 15, .8}, {true, 14, 16, 11.5, 7, 1.3, .08}, {true, 60, 58, 54, 32, .8}, {false, 86, 86, 74, 42, .8}, {false, 47, 46, 56, 32, .8}, {true, 5, 6, 10, 7, 2.6, .08}}
local DENTRO_V = {false, 38, 38, 17, 17, 1.5, 0}
function Mu.sigue(o, encoche, dt, ya)
  local V = Mu.interior and DENTRO_V or Mu.VISTAS[Mu.modo] or Mu.VISTAS[1]      -- dentro de un local: cerca, baja y mirando a la pared del fondo
  Mu.gira = V[1]
  local vx, vy = o.vx or 0, o.vy or 0
  local v = sqrt(vx * vx + vy * vy)
  local detras = V[1]
  local ade = V[7] or encoche and (detras and .3 or .55) or .25
  if v > 1 then ade = min(ade, (detras and 6 or 10) / v) end
  local ox, oy = o.x + vx * ade, o.y + vy * ade
  local s = ya and 1 or 1 - exp(-dt * 3.2)
  local q = ya and 0 or dt * (1 - s)
  cam.x, cam.y = cam.x + (ox - cam.x) * s + vx * q, cam.y + (oy - cam.y) * s + vy * q
  cam.z = cam.z + ((o.z or 0) - cam.z) * (ya and 1 or 1 - exp(-dt * 3))
  local rumbo = -pi / 2
  if detras then
    if encoche then rumbo = v > 4 and (o.vf or 0) > 0 and math.atan2(vy, vx) or o.a
    else rumbo = cam.rumbo + (v > .5 and ((o.a - cam.rumbo + pi) % (2 * pi) - pi) * .35 or 0) end
  end
  local dr = (rumbo - cam.rumbo + pi) % (2 * pi) - pi
  if detras and encoche and abs(dr) > 2.6 and (o.vf or 0) < 3 then dr = 0 end
  cam.rumbo = cam.rumbo + dr * (ya and 1 or 1 - exp(-dt * (detras and 2.4 or 5)))
  local incl = math.rad(encoche and V[2] or V[3])
  local sc = ya and 1 or 1 - exp(-dt * 2.4)
  cam.incl = cam.incl + (incl - cam.incl) * sc
  local w, h = lg.getDimensions()
  local ancho = (encoche and V[4] or V[5]) * (1 - (Mu.zoom - 5) * .075) * (1 + min(1, v / 34) * (encoche and .26 or .05)) * min(1.08, max(.78, (w / h) / 1.78))
  cam.dist = cam.dist + (ancho / 2 / tan(FOV / 2) - cam.dist) * (ya and 1 or 1 - exp(-dt * 1.8))
  cam.alto = (cam.alto or .8) + (V[6] - (cam.alto or .8)) * sc
  cam.temblor = max(0, (cam.temblor or 0) - dt * 2.4)
end
function Mu.tiembla(v) cam.temblor = min(1, max(cam.temblor or 0, v)) end
local function camara(w, h)
  local hx, hy = cos(cam.rumbo), sin(cam.rumbo)
  local cp, sp = cos(cam.incl), sin(cam.incl)
  Fx, Fy, Fz = hx * cp, hy * cp, -sp
  Rx, Ry = -hy, hx
  Ux, Uy, Uz = hx * sp, hy * sp, cp
  local q = (cam.temblor or 0) ^ 2 * .5
  local t = love.timer.getTime()
  local tx, ty = cam.x + sin(t * 61) * q, cam.y + sin(t * 47 + 1) * q
  ex, ey, ez = tx - Fx * cam.dist, ty - Fy * cam.dist, cam.z + (cam.alto or .8) - Fz * cam.dist
  kx = 1 / tan(FOV / 2); ky = kx * w / h
  local a, b = (FAR + NEAR) / (FAR - NEAR), -2 * FAR * NEAR / (FAR - NEAR)
  local dR, dU, dF = Rx * ex + Ry * ey, Ux * ex + Uy * ey + Uz * ez, Fx * ex + Fy * ey + Fz * ez
  vp[1], vp[2], vp[3], vp[4] = Rx * kx, Ry * kx, 0, -dR * kx
  vp[5], vp[6], vp[7], vp[8] = -Ux * ky, -Uy * ky, -Uz * ky, dU * ky     -- invertida: se dibuja en un lienzo
  vp[9], vp[10], vp[11], vp[12] = Fx * a, Fy * a, Fz * a, -dF * a + b
  vp[13], vp[14], vp[15], vp[16] = Fx, Fy, Fz, -dF
end
-- punto del mundo a la pantalla (0..1, 0..1) y profundidad
function Mu.proyecta(x, y, z)
  local dx, dy, dz = x - ex, y - ey, z - ez
  local d = Fx * dx + Fy * dy + Fz * dz
  if d < NEAR then return nil end
  return .5 + .5 * (Rx * dx + Ry * dy) * kx / d, .5 - .5 * (Ux * dx + Uy * dy + Uz * dz) * ky / d, d
end
local function visible(x, y, z, r)
  local dx, dy, dz = x - ex, y - ey, z - ez
  local d = Fx * dx + Fy * dy + Fz * dz
  if d < -r or d > FAR then return false end
  d = max(d, 1)
  return abs(Rx * dx + Ry * dy) * kx < d + r * kx * 1.1 and abs(Ux * dx + Uy * dy + Uz * dz) * ky < d + r * ky * 1.1
end
-- ¿se ve este punto? (con un margen de r metros) Para no hacer aparecer a nadie delante del jugador
function Mu.seve(x, y, r) return visible(x, y, 1, r + 2) end

-- Objetos -------------------------------------------------------------------
local mt = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1}
local function matriz(x, y, z, a, cab, ala, e)
  local ca, sa, cc, sc, cl, sl = cos(a), sin(a), cos(cab), sin(cab), cos(ala), sin(ala)
  mt[1], mt[2], mt[3], mt[4] = ca * cc * e, (-sa * cl - ca * sc * sl) * e, (sa * sl - ca * sc * cl) * e, x
  mt[5], mt[6], mt[7], mt[8] = sa * cc * e, (ca * cl - sa * sc * sl) * e, (-ca * sl - sa * sc * cl) * e, y
  mt[9], mt[10], mt[11], mt[12] = sc * e, cc * sl * e, cc * cl * e, z
  return mt
end
local pose, NEGRO = {0, 0, 0, 0}, {0, 0, 0}
local function pintaCoche(c, s, som)
  s:send('modelo', matriz(c.x, c.y, c.z + c.cz + .02, c.a, c.cab, c.ala, 1))
  pose[1], pose[2], pose[3], pose[4] = c.dir * .5, c.m.xe, c.m.ye, 0
  s:send('pose', pose)
  if not som then
    local k = 1 - c.danio * .35
    s:send('c1', {c.c1[1] * k, c.c1[2] * k, c.c1[3] * k}); s:send('c2', c.c2)
    s:send('destello', (c.freno > 0 or c.ia and c.v < .3) and 4 or 0)
  end
  lg.draw(modelos[c.m.id])
end
local Hu = require 'huesos'
local TALLA = {chico = 1.80, mujer = 1.71, vestido = 1.71, senor = 1.80, traje = 1.82, abuela = 1.64, rizos = 1.76, camarero = 1.82, heroe = 1.80, guardia = 1.86, turista = 1.80, corredora = 1.74}
for k, v in pairs(TALLA) do TALLA[k] = v / Hu.talla end
Mu.TALLA = TALLA
local cuadro, dtCuadro = 0, 0
local QUIETO = {vuela = true, suelo = true, levanta = true}
local function pintaPersona(p, s, som)
  if p.cuadro ~= cuadro then                              -- una vez por imagen: avanza su animación
    p.cuadro = cuadro
    local vx, vy = p.vx2 or 0, p.vy2 or 0
    p.clipFijo = p.clipDev or p.saluda and not QUIETO[p.est] and 'habla' or nil
    Hu.paso(p, dtCuadro, QUIETO[p.est] and 0 or sqrt(vx * vx + vy * vy), (TALLA[p.tipo] or 1) * (p.e or 1))
  end
  s:send('modelo', matriz(p.x, p.y, p.z + (p.cab > .3 and .14 * p.cab or 0), p.a, p.cab, p.giro or 0, p.e))
  s:send('hueso', unpack(p.pose or Hu.quieta, 1, Hu.N)); s:send('talla', TALLA[p.tipo] or 1)
  if not som then s:send('c1', p.c1); s:send('c2', p.c2); s:send('c3', p.c3); s:send('c4', p.c4) end
  lg.draw(modelos[p.tipo])
end
-- las cosas giran alrededor de su centro, no de la base
local ALTO = {caja = .3, cubo = .45, maceta = .4, mesa = .4, fruta = .3}
local function pintaCosa(o, s)
  local h = ALTO[o.t]
  matriz(o.x, o.y, 0, o.a, o.cab, o.ala, 1)
  local z = o.z + h * max(.75, abs(mt[11]))
  mt[4], mt[8], mt[12] = o.x - mt[3] * h, o.y - mt[7] * h, z - mt[11] * h
  s:send('modelo', mt)
  lg.draw(modelos[o.m])
end

-- Marcas de los frenazos ----------------------------------------------------------
local nf = 0
function Mu.limpia() Mu.polvo = {}; nf = 0; if frenadas then for i = 1, 3600 do frenadas:setVertex(i, 0, 0, -5, .5, .5, 1, 1, 0, 0, 0, 0, 0, 0) end end end
function Mu.frenazo(c)
  local ca, sa = cos(c.a), sin(c.a)
  local v2 = c.vx * c.vx + c.vy * c.vy
  local on = c.desl > 2.4 and v2 > 6
  for i = -1, 1, 2 do
    local x, y = c.x - ca * c.m.xe - sa * i * c.m.ye, c.y - sa * c.m.xe + ca * i * c.m.ye
    local k = i < 0 and 'fa' or 'fb'
    local q = c[k]
    if on then
      if not q then c[k] = {x, y}
      else
        local dx, dy = x - q[1], y - q[2]
        local d = sqrt(dx * dx + dy * dy)
        if d > .45 then
          if d < 4 then
            local nx, ny = -dy / d * .11, dx / d * .11
            local z, al = Q.altura(x, y) + .02, min(.55, .16 + c.desl * .035)
            local b = nf * 6
            local function v(j, px, py) frenadas:setVertex(b + j, px, py, z, .5, .5, 1, 1, .12, .11, .12, al, 0, 0) end
            v(1, q[1] + nx, q[2] + ny); v(2, x + nx, y + ny); v(3, x - nx, y - ny); v(4, q[1] + nx, q[2] + ny); v(5, x - nx, y - ny); v(6, q[1] - nx, q[2] - ny)
            nf = (nf + 1) % 600
          end
          q[1], q[2] = x, y
        end
      end
    else c[k] = nil end
  end
end

-- Humo, chispas y polvo ----------------------------------------------------------
Mu.polvo = {}
local function part(tipo, x, y, z, vx, vy, vz, r, vida, col, alfa, crece)
  local L = Mu.polvo
  if #L > 380 then return end
  L[#L + 1] = {k = tipo, x = x, y = y, z = z, vx = vx, vy = vy, vz = vz, r = r, t = 0, vida = vida, c = col, al = alfa or .5, cr = crece or 0, g = rnd() * 6.28, vg = (rnd() - .5) * 1.6}
end
local HUMO, ARENA, CHISPA, TIERRA = {.86, .85, .84}, {.90, .80, .60}, {1, .82, .36}, {.45, .32, .22}
function Mu.humea(c, dt)
  local v = sqrt(c.vx * c.vx + c.vy * c.vy)
  local arena = Q.arena(c.x, c.y)
  c.pp = (c.pp or 0) + dt * (arena and v * 1.2 or (c.desl > 2.4 and v > 3) and 26 or 0)
  while c.pp > 1 do
    c.pp = c.pp - 1
    local l = rnd() < .5 and -1 or 1
    local ca, sa = cos(c.a), sin(c.a)
    part(1, c.x - ca * c.m.xe - sa * l * c.m.ye, c.y - sa * c.m.xe + ca * l * c.m.ye, c.z + .15, c.vx * .1 + rnd() - .5, c.vy * .1 + rnd() - .5, .5 + rnd() * .5, .35, .7 + rnd() * .5, arena and ARENA or HUMO, arena and .55 or .34, 1.7)
  end
  if c.danio > .75 and rnd() < dt * 14 then part(1, c.x + cos(c.a) * c.m.l, c.y + sin(c.a) * c.m.l, c.z + .9, c.vx * .5, c.vy * .5, 1.4, .25, 1.3, {.3, .3, .32}, .5, 1) end
end
function Mu.estalla(t, x, y, v)
  local z = Q.altura(x, y)
  if t == 'golpe' then
    for _ = 1, min(12, 2 + floor(v)) do local a = rnd() * 6.28; part(2, x, y, z + .6, cos(a) * (2 + v * .4), sin(a) * (2 + v * .4), 2 + rnd() * 3, .035 + rnd() * .03, .35 + rnd() * .3, CHISPA, 1) end
    for _ = 1, 3 do local a = rnd() * 6.28; part(1, x, y, z + .5, cos(a), sin(a), .8, .3, .6, HUMO, .3, 1.5) end
  elseif t == 'trasto' then
    for _ = 1, 7 do local a = rnd() * 6.28; part(2, x, y, z + .5, cos(a) * 3, sin(a) * 3, 2 + rnd() * 3, .05 + rnd() * .05, .7, rnd() < .5 and TIERRA or ARENA, 1) end
  elseif t == 'atropello' then
    for _ = 1, 6 do local a = rnd() * 6.28; part(1, x, y, z + .4, cos(a) * 1.5, sin(a) * 1.5, .8, .3, .6, ARENA, .45, 1.6) end
  end
end
-- agua de la fuente de la plaza
local AGUA = {.86, .95, 1}
function Mu.fuente(dt)
  local f = P.fuente
  if (f[1] - cam.x) ^ 2 + (f[2] - cam.y) ^ 2 < 2400 then
    Mu.pf = (Mu.pf or 0) + dt * (Mu.calidad == 1 and 40 or 90)
    while Mu.pf > 1 do
      Mu.pf = Mu.pf - 1
      local a = rnd() * 6.283
      local v = rnd() < .5 and .5 or 1.5 + rnd() * .5
      part(2, f[1], f[2], 2.7, cos(a) * v, sin(a) * v, v < 1 and 4.6 + rnd() or 4.2, .05 + rnd() * .04, v < 1 and .85 or 1.02, AGUA, .75)
    end
  end
end
function Mu.mueve(dt)
  local L, n = Mu.polvo, 0
  for i = 1, #L do
    local p = L[i]
    p.t = p.t + dt
    if p.t < p.vida then
      if p.k == 1 then local f = 1 - 1.6 * dt; p.vx, p.vy, p.vz = p.vx * f, p.vy * f, p.vz * f; p.r = p.r + p.cr * dt * (1 - p.t / p.vida * .6); p.g = p.g + p.vg * dt
      else p.vz = p.vz - 13 * dt end
      p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, max(.03, p.z + p.vz * dt)
      n = n + 1; L[n] = p
    end
  end
  for i = n + 1, #L do L[i] = nil end
end

-- Dibujo --------------------------------------------------------------------------
local ID = {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1}
local TECHO = {900, 1200, 1500}                          -- alto máximo del lienzo según la calidad
local abre = 0
local tapan, sueltas = {}, {}
-- ¿la pieza p (caja con altura) está entre la cámara y el punto (x, y, z)?
local function tapa(p, x, y, z)
  if not p[3] then return false end
  local t0, t1 = 0, 1
  local function eje(o, d, a, b)
    if abs(d) < 1e-6 then return o >= a and o <= b end
    local u, v = (a - o) / d, (b - o) / d
    if u > v then u, v = v, u end
    t0, t1 = max(t0, u), min(t1, v)
    return t0 <= t1
  end
  return eje(x, ex - x, p[3], p[5]) and eje(y, ey - y, p[4], p[6]) and eje(z, ez - z, 0, p[7]) and t1 > .004
end
local FASE = {'r', 'a', 'v'}
local CLUZ = {r = {1, .16, .10}, a = {1, .72, .10}, v = {.15, .95, .42}}
local lens = {}
-- gaviotas: tres grupos que dan vueltas sin prisa por encima de los tejados
local function gaviotas(t, cada)
  for i = 1, 9 do
    local g, k = floor((i - 1) / 3), i * 1.7
    local w = .16 + g * .02
    local f = t * w + g * 2.1 - (i % 3) * .16
    local gx, gy = 270 + 200 * cos(g * 2.4 + t * .013), P.costa - 70 + 62 * sin(g * 1.9 + t * .017)
    local R1 = 24 + g * 7 + (i % 3) * 2.2
    local x, y, z = gx + cos(f) * R1, gy + sin(f) * R1 * .8, 21 + g * 2.5 + (i % 3) + sin(t * .4 + k) * 1.2
    local planea = sin(t * .5 + k) > .1
    cada(x, y, z, f + pi / 2, planea and .16 + sin(t * 1.3 + k) * .05 or sin(t * 7 + k) * .42 + .1)
  end
end
-- coches con las luces puestas: los que lleva alguien
local function luces(c) return c.ia or c == M.yo or c == M.con or c.hum or c.rem and abs(c.v or 0) > .5 end
local function brilla(w, h)                              -- resplandor a un sexto del tamaño
  local bw, bh = max(8, floor(w / 6)), max(8, floor(h / 6))
  if not bri1 or bri1:getWidth() ~= bw or bri1:getHeight() ~= bh then
    if bri1 then bri1:release(); bri2:release() end
    bri1, bri2 = lg.newCanvas(bw, bh, {dpiscale = 1}), lg.newCanvas(bw, bh, {dpiscale = 1})
  end
  lg.setBlendMode('replace', 'premultiplied')
  lg.setCanvas(bri1); lg.setShader(sB); sB:send('corte', .80 - .28 * A.noche); lg.draw(lienzo, 0, 0, 0, bw / w, bh / h)
  lg.setShader(sD)
  for _ = 1, 2 do
    sD:send('d', {1.25 / bw, 0}); lg.setCanvas(bri2); lg.draw(bri1)
    sD:send('d', {0, 1.25 / bh}); lg.setCanvas(bri1); lg.draw(bri2)
  end
  return bri1
end
local function pintaHalos(t)                             -- encima de todo lo que no los tape
  lg.setShader(sL); lg.setBlendMode('add', 'premultiplied'); lg.setDepthMode('lequal', false)
  sL:send('vp', vp); sL:send('der', {Rx, Ry, 0}); sL:send('arr', {Ux, Uy, Uz})
  sL:send('fuerza', A.noche * .75); sL:send('modelo', ID); lg.draw(halos)
  for _, c in ipairs(M.cerca) do
    if luces(c) and visible(c.x, c.y, .8, c.m.larg + 1) then
      sL:send('fuerza', A.noche * (c.freno > 0 and 1.1 or .8)); sL:send('modelo', matriz(c.x, c.y, c.z + c.cz + .02, c.a, c.cab, c.ala, 1)); lg.draw(haloCoche[c.m.id])
    end
  end
  if visible(34, 269, 12, 72) then sL:send('fuerza', A.noche); sL:send('modelo', matriz(34, 269, 13.9, t * .5, 0, 0, 1)); lg.draw(destelloFaro) end
end
local function pintaHaces(sx, sy, lado)                  -- los faros alumbran el suelo
  lg.setShader(sZ); lg.setBlendMode('add', 'premultiplied'); sZ:send('zv', {sx, sy, 0, 0}); sZ:send('suelo', {0, 1 / lado})
  for _, c in ipairs(M.cerca) do if luces(c) and abs(c.x - sx) < lado * .5 + 18 and abs(c.y - sy) < lado * .5 + 18 then sZ:send('modelo', matriz(c.x + cos(c.a) * c.m.larg, c.y + sin(c.a) * c.m.larg, 0, c.a, 0, 0, 1)); lg.draw(haz) end end
  lg.setBlendMode('replace')
end
local function mandaLuz()
  for _, s in ipairs{sG, sC, sH, sF, sFH, sO, sR, sT, sM} do
    for k, x in pairs{cSol = A.sol, cSuelo = A.suelo, cCielo = A.cielo, cFarola = A.farola, bruma = A.bruma, nube = A.nube, noche = A.noche, prende = A.prende, lejos = cam.dist * .92} do if s:hasUniform(k) then s:send(k, x) end end
  end
end
local function pintaPolvo(w)
  Mu.qP = Mu.qP or lg.newQuad(0, 0, 128, 128, 256, 128); Mu.qG = Mu.qG or lg.newQuad(128, 0, 128, 128, 256, 128)
  for _, p in ipairs(Mu.polvo) do
    local x, y, d = Mu.proyecta(p.x, p.y, p.z)
    if x and x > -.1 and x < 1.1 and y > -.1 and y < 1.1 then
      local s, f, c = p.r * kx * w * .5 / d, p.t / p.vida, p.c
      if p.k == 1 then loteP:setColor(c[1] * Mu.lz, c[2] * Mu.lz, c[3] * Mu.lz, p.al * min(1, p.t * 9) * (1 - f)); loteP:add(Mu.qP, x * w, y * lg.getHeight(), p.g, s / 58, s / 58, 64, 64)
      else loteP:setColor(c[1], c[2], c[3], p.al * min(1, (1 - f) * 3)); loteP:add(Mu.qG, x * w, y * lg.getHeight(), 0, s / 40, s / 40, 64, 64) end
    end
  end
  lg.setColor(1, 1, 1); lg.draw(loteP)
end
-- hojas recortadas: van en su propia malla; las de las piezas que se abren se dejan para el final
local ejeH = {0, 0, 0, 0}
local function pintaHojas(ojo, t)
  lg.setShader(sF); sF:send('vp', vp); if sF:hasUniform 'ojo' then sF:send('ojo', ojo) end
  sF:send('viento', 0)
  if Mu.interior then lg.draw(dentro); lg.draw(iconos) else lg.draw(letreros); sF:send('brillo', .55); lg.draw(iconos); sF:send('brillo', 0) end
  sF:send('viento', t % 1000)
  for _, b in ipairs(Mu.bloques) do
    if b.ve and b.hn > 0 then
      local desde = b.ha
      for _, p in ipairs(b.p) do
        if p.abre and p.h then
          if p.h[1] + 1 > desde then hojas:setDrawRange(desde, p.h[1] + 1 - desde); lg.draw(hojas) end
          desde = p.h[1] + p.h[2] + 1
        end
      end
      if desde < b.ha + b.hn then hojas:setDrawRange(desde, b.ha + b.hn - desde); lg.draw(hojas) end
      Mu.triangulos = Mu.triangulos + b.hn / 3
    end
  end
end
local function huecoHojas(ojo, t, nt, radio)
  lg.setShader(sFH); sFH:send('vp', vp); sFH:send('ojo', ojo); sFH:send('eje', ejeH); sFH:send('abre', radio); sFH:send('viento', t % 1000)
  for i = 1, nt do
    local p = tapan[i]
    if p.h then hojas:setDrawRange(p.h[1] + 1, p.h[2]); lg.draw(hojas) end
    p.abre = nil; tapan[i] = nil
  end
end
local function acaba(w, h, k, pw, ph)                    -- del lienzo a la pantalla, con el resplandor y el color
  local bri = Mu.calidad > 1 and brilla(pw, ph)
  lg.setCanvas(); lg.setShader(sA)
  if bri then sA:send('tBrillo', bri) end
  sA:send('brillo', bri and A.brillo or 0); sA:send('tono', A.tono)
  sA:send('inv', {1 / (w * k), 1 / (h * k)}); lg.setBlendMode('replace', 'premultiplied')
  lienzo:setFilter('linear', 'linear')
  lg.draw(lienzo, 0, 0, 0, w / pw, h / ph)
end
local function preparaLienzo(pw, ph, ms)
  if pw ~= lw or ph ~= lh or ms ~= lms then
    lw, lh, lms = pw, ph, ms
    if lienzo then lienzo:release(); fondo:release() end
    local fm = lg.getCanvasFormats(false)
    local prof = fm.depth24 and 'depth24' or fm.depth32f and 'depth32f' or fm.depth24stencil8 and 'depth24stencil8' or 'depth16'
    lienzo = lg.newCanvas(pw, ph, {dpiscale = 1, msaa = ms})
    fondo = lg.newCanvas(pw, ph, {dpiscale = 1, msaa = ms, format = prof, readable = false})
  end
end
-- cosas sueltas y gente, cada una con su lámina
local function pintaPeaton(ojo, zs, quien, encoche)
  local antes = lg.getShader()
  for i, s in ipairs{sT, sR} do
    lg.setShader(s); s:send('vp', vp); s:send('ojo', ojo); s:send('persona', i - 1); if s:hasUniform('tipo') then s:send('tipo', i == 1 and 0 or 2) end
    if s:hasUniform 'zs' then s:send('zs', zs); s:send('tSombra', lSombra) end
    if i == 1 then
      s:send('c1', {1, 1, 1}); s:send('c2', {1, 1, 1}); if s:hasUniform 'destello' then s:send('destello', 0) end; if s:hasUniform 'faros' then s:send('faros', 0) end
      for _, o in ipairs(G.cerca) do if visible(o.x, o.y, .5, 1) then pintaCosa(o, s) end end
    else
      for _, p in ipairs(G.lista) do if visible(p.x, p.y, 1, 1.2) then pintaPersona(p, s) end end
      if not encoche then pintaPersona(quien, s) end
    end
  end
  lg.setShader(antes)
end
local function pintaSemaforos()
  for _, q in ipairs(Q.semaforos) do
    if visible(q[1], q[2], 3, 6) then
      do
        do
          local f = Q.semaforo(q[4], q[3])
          local x, y = q[1] - cos(q[3]) * .2, q[2] - sin(q[3]) * .2
          for n, l in ipairs(FASE) do
            local on = l == f
            local cl = CLUZ[l]
            sO:send('c1', on and cl or {cl[1] * .28, cl[2] * .28, cl[3] * .28}); sO:send('destello', on and 1.5 or -.9)
            sO:send('modelo', matriz(x, y, P.bordillo + 3.80 - n * .35, 0, 0, 0, on and .17 or .13)); lg.draw(modelos.luz)
          end
        end
      end
    end
  end
end
local function pintaSombras(t, quien, encoche, sx, sy, lado, VUELAN)
  local S = P.sol
  local function cae(o, r) return abs(o.x - sx) < lado * .5 + r and abs(o.y - sy) < lado * .5 + r end
  lg.setCanvas(lSombra); lg.clear(0, 0, 0, 1); lg.setShader(sS); lg.setBlendMode('replace')
  sS:send('zv', {sx, sy, -S[1] / S[3], -S[2] / S[3]})
  sS:send('tipo', 1)
  for _, c in ipairs(M.cerca) do if cae(c, 3) then sS:send('suelo', {c.z, 1 / lado}); pintaCoche(c, sS, true) end end
  lg.setShader(sSP); sSP:send('zv', {sx, sy, -S[1] / S[3], -S[2] / S[3]})
  for _, p in ipairs(G.lista) do if cae(p, 1) then sSP:send('suelo', {Q.altura(p.x, p.y), 1 / lado}); pintaPersona(p, sSP, true) end end
  if not encoche then sSP:send('suelo', {Q.altura(quien.x, quien.y), 1 / lado}); pintaPersona(quien, sSP, true) end
  lg.setShader(sS); sS:send('tipo', 0)
  for _, o in ipairs(G.cerca) do if cae(o, 1) then sS:send('suelo', {Q.altura(o.x, o.y), 1 / lado}); pintaCosa(o, sS) end end

  if VUELAN then
    sS:send('tipo', 3)
    gaviotas(t, function(x, y, z, a, al)
      if abs(x - S[1] / S[3] * z - sx) < lado * .5 + 1 and abs(y - S[2] / S[3] * z - sy) < lado * .5 + 1 then
        sS:send('suelo', {.15, 1 / lado}); sS:send('modelo', matriz(x, y, z, a, 0, 0, 1)); pose[1], pose[2], pose[3], pose[4] = al, 0, 0, 0; sS:send('pose', pose); lg.draw(gaviota)
      end
    end)
  end
end
function Mu.dibuja(t, quien, encoche, dt)
  A.dentro = Mu.interior
  A.pon(Q.t, dt)
  local DEN = Mu.interior or false
  local NOCHE = A.noche > .01
  local w, h = lg.getDimensions()
  local k = lg.getDPIScale()
  local pw, ph = floor(w * k), floor(h * k)
  local e = min(1, TECHO[Mu.calidad] / ph)
  pw, ph = floor(pw * e), floor(ph * e)
  local ms = Mu.calidad == 1 and 0 or min(Mu.calidad == 2 and 2 or 4, lg.getSystemLimits().canvasmsaa)
  preparaLienzo(pw, ph, ms)
  camara(pw, ph)
  lg.push('all'); lg.origin(); lg.setColor(1, 1, 1)
  -- sombras de coches, gente y cosas
  local lado = Mu.gira and 76 or cam.dist * 1.15
  local sx, sy = cam.x + cos(cam.rumbo) * (Mu.gira and 22 or 3), cam.y + sin(cam.rumbo) * (Mu.gira and 22 or 3)
  local VUELAN = Mu.calidad > 1 and A.noche < .7 and not DEN
  cuadro, dtCuadro = cuadro + 1, dt or 0
  pintaSombras(t, quien, encoche, sx, sy, lado, VUELAN)
  if NOCHE then pintaHaces(sx, sy, lado) end

  -- mundo
  mandaLuz()
  lg.setCanvas{lienzo, depthstencil = fondo}
  if DEN then lg.clear(.045, .045, .055, 1, true, 1) else lg.clear(sqrt(A.bruma[1]), sqrt(A.bruma[2]), sqrt(A.bruma[3]), 1, true, 1) end
  lg.setDepthMode('lequal', true)
  local ojo = {ex, ey, ez}
  lg.setShader(sG); sG:send('vp', vp); if sG:hasUniform 'ojo' then sG:send('ojo', ojo) end
  sG:send('zs', {sx, sy, 1 / lado, 0}); sG:send('tSombra', lSombra)
  if not DEN then
    for i = 1, #suelos do lg.draw(suelos[i]) end
    lg.setBlendMode('alpha'); lg.setDepthMode('lequal', false); lg.draw(calcos[1]); lg.draw(calcos[2]); lg.draw(frenadas); lg.setBlendMode('replace'); lg.setDepthMode('lequal', true)
  end
  if not DEN and visible(cam.x, P.costa + 25, 0, 40) then lg.setShader(sM); sM:send('vp', vp); sM:send('ojo', ojo); sM:send('t', t % 1000); lg.draw(mar) end
  -- ciudad: lo que tapa al jugador se dibuja al final con un agujero
  local qx, qy, qz = quien.x, quien.y, (quien.z or 0) + .6
  lg.setShader(sC); sC:send('vp', vp); if sC:hasUniform 'ojo' then sC:send('ojo', ojo) end
  local nt = 0
  Mu.triangulos = 0
  for _, b in ipairs(Mu.bloques) do
    b.ve = b.dentro == DEN and visible(b.x, b.y, 4, b.r + 6)
    if b.ve then
      local mx, my = (qx + ex) / 2, (qy + ey) / 2
      local cerca = abs(b.x - mx) < b.r + abs(ex - qx) / 2 + 4 and abs(b.y - my) < b.r + abs(ey - qy) / 2 + 4
      local desde = b.a
      if cerca then
        for _, p in ipairs(b.p) do
          if tapa(p, qx, qy, qz) or tapa(p, qx + 1.2, qy, qz) or tapa(p, qx - 1.2, qy, qz) then
            nt = nt + 1; tapan[nt] = p; p.abre = true
            if p[1] + 1 > desde then ciudad:setDrawRange(desde, p[1] + 1 - desde); lg.draw(ciudad) end
            desde = p[1] + p[2] + 1
          end
        end
      end
      if desde < b.a + b.n then ciudad:setDrawRange(desde, b.a + b.n - desde); lg.draw(ciudad) end
      Mu.triangulos = Mu.triangulos + b.n / 3
    end
  end
  pintaHojas(ojo, t)
  -- coches, gente, cosas y luces de los semáforos
  lg.setShader(sO); sO:send('vp', vp); sO:send('ojo', ojo); sO:send('persona', 0); sO:send('tipo', 1); sO:send('zs', {sx, sy, 1 / lado, 0}); sO:send('tSombra', lSombra)
  for _, c in ipairs(M.cerca) do if visible(c.x, c.y, .8, c.m.larg + .5) then sO:send('faros', luces(c) and A.noche or 0); pintaCoche(c, sO) end end
  sO:send('faros', 0)
  sO:send('tipo', 0); sO:send('c1', {1, 1, 1}); sO:send('c2', {1, 1, 1}); sO:send('destello', 0)
  pintaPeaton(ojo, {sx, sy, 1 / lado, 0}, quien, encoche)
  pintaSemaforos()
  sO:send('destello', 0)
  if VUELAN then
    sO:send('persona', 0); sO:send('tipo', 3); sO:send('c1', {1, 1, 1}); sO:send('c2', {1, 1, 1})
    gaviotas(t, function(x, y, z, a, al)
      if visible(x, y, z, 2) then sO:send('modelo', matriz(x, y, z, a, 0, 0, 1)); pose[1], pose[2], pose[3], pose[4] = al, 0, 0, 0; sO:send('pose', pose); lg.draw(gaviota) end
    end)
  end
  -- lo que tapa
  abre = abre + ((nt > 0 and 1 or 0) - abre) * (1 - exp(-(dt or .016) * 9))
  if nt > 0 then
    local dx, dy, dz = qx - ex, qy - ey, qz - ez
    local d = sqrt(dx * dx + dy * dy + dz * dz)
    lg.setShader(sH); sH:send('vp', vp); sH:send('ojo', ojo); ejeH[1], ejeH[2], ejeH[3], ejeH[4] = dx / d, dy / d, dz / d, d - .8; local radio = max(.05, abre * (encoche and 5.5 or 3.6)); sH:send('eje', ejeH); sH:send('abre', radio)
    for i = 1, nt do ciudad:setDrawRange(tapan[i][1] + 1, tapan[i][2]); lg.draw(ciudad) end
    huecoHojas(ojo, t, nt, radio)
  end
  if NOCHE then pintaHalos(t) end
  lg.setDepthMode()
  acaba(w, h, k, pw, ph)
  lg.setShader(); lg.setBlendMode('alpha')
  -- humo y chispas por encima
  loteP:clear()
  Mu.lz = min(1, .30 + .55 * (A.sol[1] + A.sol[2] + A.sol[3]) / 3.56 + .15 * (1 - A.noche))
  pintaPolvo(w)
  lg.pop()
end
return Mu
