"""Genera los gráficos renderizados de Golazo: futbolistas, balón y textura de césped.

Cada futbolista se modela en 3D (cápsulas y elipsoides), se ilumina con una luz de estadio y se
guarda por capas de material (piel, pelo, camiseta, pantalón, medias, botas, contorno, brillo y
sombra proyectada) en 8 direcciones y 30 poses. El juego tiñe cada capa con los colores del equipo.
Para ahorrar memoria, cada PNG lleva dos capas: (R = luz, G = alfa) y (B = luz, A = alfa).

   python3 sprites.py ../Golazo/sprites"""
import sys, os, math
import numpy as np
from PIL import Image, ImageFilter

CELL = 128            # píxeles de cada celda
SS = 3                # supermuestreo
PXM = 48.0            # píxeles por metro
N = CELL*SS
ELEV = math.radians(62)
DIR = np.array([0, math.cos(ELEV), -math.sin(ELEV)])      # rayos de cámara: hacia el norte y hacia abajo
SUP = np.array([0, math.sin(ELEV), math.cos(ELEV)])       # "arriba" de la pantalla
GROUND_OFF = .22      # los pies caen 0,22 m por debajo del centro de la celda
LIGHT = np.array([-.45, -.25, 1.0]); LIGHT /= np.linalg.norm(LIGHT)
HALF = LIGHT - DIR; HALF /= np.linalg.norm(HALF)
MATS = ['skin', 'hair', 'hands', 'shirt', 'shirt2', 'shorts', 'socks', 'boots']
PATTERNS = ['solid', 'stripes', 'band', 'sash']
NDIR = 8
PACK = [('shadow', 'outline'), ('boots', 'socks'), ('skin', 'shorts'), ('shirt', 'shirt2_solid'),
        ('shirt2_stripes', 'shirt2_band'), ('shirt2_sash', 'hands'), ('hair', 'spec')]

def v(*a): return np.array(a, dtype=float)
def rotx(p, a):
    c, s = math.cos(a), math.sin(a); return v(p[0], p[1]*c - p[2]*s, p[1]*s + p[2]*c)
def roty(p, a):
    c, s = math.cos(a), math.sin(a); return v(p[0]*c + p[2]*s, p[1], -p[0]*s + p[2]*c)
def rotz(p, a):
    c, s = math.cos(a), math.sin(a); return v(p[0]*c - p[1]*s, p[0]*s + p[1]*c, p[2])

# ---------------------------------------------------------------- poses
def pose(legs, arms, lean=0.0, twist=0.0, pelz=.94, stance=.1, armsAbs=None):
    """legs = {'L': (muslo, rodilla), 'R': ...}; arms = {'L': (hombro, codo, apertura), ...}. Ángulos en radianes.
    y = hacia delante, x = derecha, z = arriba."""
    J = {}
    pel = v(0, 0, pelz)
    up = rotx(v(0, 0, 1), lean)
    J['pelvis'] = pel
    J['chest'] = pel + up*.42
    J['neck'] = pel + up*.58
    J['head'] = pel + up*.75
    for side, sg in (('L', -1), ('R', 1)):
        th, kn = legs[side]
        hip = pel + v(stance*sg, 0, 0)
        knee = hip + rotx(v(0, 0, -.45), th)
        ankle = knee + rotx(v(0, 0, -.43), th - kn)
        toe = ankle + rotx(v(0, .17, -.02), (th - kn)*.55)
        J['hip'+side], J['knee'+side], J['ankle'+side], J['toe'+side] = hip, knee, ankle, toe
        sh = J['chest'] + rotz(v(.22*sg, 0, 0), twist) + up*.03
        if armsAbs:
            e, h = armsAbs[side]
            elbow, hand = sh + e, sh + e + h
        else:
            a, el, ab = arms[side]
            elbow = sh + rotx(v(.05*sg + .22*sg*ab, 0, -.27*(1 - .5*ab)), a)
            hand = elbow + rotx(v(.02*sg + .1*sg*ab, 0, -.25), a + el)
        J['sh'+side], J['elbow'+side], J['hand'+side] = sh, elbow, hand
    return J

# Carrera por fotogramas clave de una pierna: (fase, muslo, rodilla). Fase 0 = el pie toca el suelo por delante.
RUN_KEYS = [(0.00, .30, .15), (0.12, .06, .40), (0.28, -.32, .22), (0.42, -.12, .80),
            (0.58, .30, 1.20), (0.75, .66, 1.10), (0.90, .42, .50)]
# (Desde arriba la zancada se ve entera y el cuerpo acortado: con ángulos reales parece que hacen el spagat.)

def _cyc(keys, col, f):
    """Interpolación cúbica periódica (Catmull-Rom) de la columna col en la fase f (0..1)."""
    n = len(keys)
    f %= 1.0
    for i in range(n):
        t0 = keys[i][0]; t1 = keys[(i + 1) % n][0] + (1 if i == n - 1 else 0)
        if t0 <= f < t1 or (i == n - 1 and f >= t0):
            u = (f - t0)/(t1 - t0)
            p0, p1, p2, p3 = (keys[(i + k) % n][col] for k in (-1, 0, 1, 2))
            return .5*((2*p1) + (-p0 + p2)*u + (2*p0 - 5*p1 + 4*p2 - p3)*u*u + (-p0 + 3*p1 - 3*p2 + p3)*u**3)
    return keys[0][col]

def run(ph):
    """Carrera: apoyo corto bajo el cuerpo, talón arriba al recoger, rodilla al frente y brazos en contra."""
    f = ph/(2*math.pi)
    legs, arms = {}, {}
    for side, off in (('R', 0.0), ('L', .5)):
        q = f + off
        legs[side] = (_cyc(RUN_KEYS, 1, q), max(.05, _cyc(RUN_KEYS, 2, q)))
        sw = -math.cos(2*math.pi*(q - .75))            # el brazo va adelante cuando su pierna va atrás
        arms[side] = (.05 + (.38 if sw > 0 else .6)*sw, 1.15, .05)
    twist = -.2*math.cos(2*math.pi*(f - .75))
    pelz = .93 - .03*math.cos(4*math.pi*(f - .12))
    return pose(legs, arms, lean=.14, twist=twist, pelz=pelz, stance=.06)

# Trote: zancada corta, cuerpo erguido y brazos bajos.
JOG_KEYS = [(0.00, .22, .12), (0.14, .04, .30), (0.32, -.22, .18), (0.46, -.10, .55),
            (0.62, .18, .80), (0.78, .40, .70), (0.92, .30, .35)]

def jog(ph):
    f = ph/(2*math.pi)
    legs, arms = {}, {}
    for side, off in (('R', 0.0), ('L', .5)):
        q = f + off
        legs[side] = (_cyc(JOG_KEYS, 1, q), max(.05, _cyc(JOG_KEYS, 2, q)))
        sw = -math.cos(2*math.pi*(q - .78))
        arms[side] = (.04 + .3*sw, .9, .08)
    return pose(legs, arms, lean=.07, twist=-.12*math.cos(2*math.pi*(f - .78)),
                pelz=.94 - .02*math.cos(4*math.pi*(f - .14)), stance=.075)

# Andar: paso corto, rodilla que apenas sube y brazos sueltos.
WALK_KEYS = [(0.00, .26, .04), (0.15, .08, .10), (0.35, -.18, .06), (0.50, -.28, .25),
             (0.65, -.05, .70), (0.80, .22, .45), (0.92, .30, .12)]
def walk(ph):
    f = ph/(2*math.pi)
    legs, arms = {}, {}
    for side, off in (('R', 0.0), ('L', .5)):
        q = f + off
        legs[side] = (_cyc(WALK_KEYS, 1, q), max(.03, _cyc(WALK_KEYS, 2, q)))
        sw = -math.cos(2*math.pi*(q - .8))
        arms[side] = (.03 + .2*sw, .35, .1)
    return pose(legs, arms, lean=.03, twist=-.07*math.cos(2*math.pi*(f - .8)), pelz=.94 - .012*math.cos(4*math.pi*(f - .15)), stance=.08)

def idle():
    return pose({'L': (.04, .12), 'R': (-.04, .12)}, {'L': (.08, .4, .28), 'R': (.08, .4, .28)}, lean=.04, stance=.13)

def tilt(J, fn, z):
    pel = J['pelvis']
    return {k: fn(p - pel) + v(0, 0, z) for k, p in J.items()}

FOOT_A = -1.0
def frameJoints(kind, ph=0.0):
    if kind == 'idle': return idle()
    if kind == 'run': return run(ph)
    if kind == 'jog': return jog(ph)
    if kind == 'ready':      # en guardia: rodillas flexionadas, pies abiertos y brazos separados
        return pose({'L': (.3, .62), 'R': (.3, .62)}, {'L': (.2, .75, .5), 'R': (.2, .75, .5)}, lean=.2, pelz=.85, stance=.21)
    if kind == 'jump':       # salto de cabeza
        return pose({'L': (-.12, .55), 'R': (.12, .3)}, {'L': (-.35, .5, .55), 'R': (-.35, .5, .55)}, lean=-.06, pelz=.98, stance=.09)
    if kind == 'pass':       # pase con el interior: pierna corta, cuerpo sobre el balón
        return pose({'R': (.5, .32), 'L': (-.1, .3)}, {'L': (-.25, .6, .45), 'R': (.3, .6, .45)}, lean=.12, twist=-.22, pelz=.91, stance=.1)
    if kind == 'rue':        # lamento: manos a la cabeza
        return pose({'L': (.05, .1), 'R': (-.05, .1)}, None, lean=-.04, pelz=.94, stance=.12,
                    armsAbs={'L': (v(-.2, .04, .1), v(.1, 0, .2)), 'R': (v(.2, .04, .1), v(-.1, 0, .2))})
    if kind == 'trap':       # control: pie adelantado que amortigua, brazos abiertos
        return pose({'R': (.55, .8), 'L': (-.06, .22)}, {'L': (-.2, .5, .7), 'R': (.15, .5, .7)}, lean=-.03, twist=.15, pelz=.92, stance=.1)
    if kind == 'kneel':      # levantándose: una rodilla en tierra y las manos al suelo
        return pose({'L': (1.45, 1.45), 'R': (-.1, 1.5)}, {'L': (.95, .15, .25), 'R': (.95, .15, .25)}, lean=.55, pelz=.5, stance=.13)
    if kind == 'shield':     # protegiendo el balón: piernas flexionadas y brazos muy abiertos
        return pose({'L': (.25, .5), 'R': (.25, .5)}, {'L': (-.1, .3, .95), 'R': (-.1, .3, .95)}, lean=.12, pelz=.87, stance=.2)
    if kind == 'poke':       # entrada de pie: mete la pierna
        return pose({'R': (.95, .15), 'L': (-.35, .5)}, {'L': (.3, .6, .6), 'R': (-.4, .5, .6)}, lean=.05, twist=-.2, pelz=.84, stance=.1)
    if kind == 'punch':      # portero despejando de puños
        return pose({'L': (-.1, .45), 'R': (.12, .25)}, None, lean=-.04, pelz=1.0, stance=.1,
                    armsAbs={'L': (v(-.12, .02, -.22), v(.03, .1, -.16)), 'R': (v(.08, .1, .28), v(-.02, .08, .27))})
    if kind == 'card':       # árbitro enseñando tarjeta: brazo recto arriba
        return pose({'L': (.05, .1), 'R': (-.05, .1)}, None, lean=-.03, pelz=.94, stance=.12,
                    armsAbs={'L': (v(-.08, 0, -.27), v(0, .03, -.25)), 'R': (v(.05, .02, .28), v(0, .02, .27))})
    if kind == 'tussle':     # hombro con hombro: carga con el hombro y el brazo abierto
        return pose({'L': (.32, .4), 'R': (-.28, .55)}, {'L': (-.2, .9, .2), 'R': (.3, 1.1, .8)}, lean=.1, twist=.45, pelz=.92, stance=.11)
    if kind == 'hold':       # portero con el balón contra el pecho
        return pose({'L': (.05, .12), 'R': (-.05, .12)}, None, lean=.05, pelz=.94, stance=.13,
                    armsAbs={'L': (v(-.08, .12, -.2), v(.16, .14, .06)), 'R': (v(.08, .12, -.2), v(-.16, .14, .06))})
    if kind == 'windup':
        return pose({'R': (-.85, 1.15), 'L': (.25, .3)}, {'L': (.75, .9, .2), 'R': (-.7, .6, .35)}, lean=.1, twist=.3, pelz=.93)
    if kind == 'strike':
        return pose({'R': (1.05, .08), 'L': (-.22, .28)}, {'L': (-.5, .5, .75), 'R': (.25, .5, .8)}, lean=-.12, twist=-.3, pelz=.95)
    if kind == 'celebrate':
        return pose({'L': (.06, .1), 'R': (-.06, .1)}, None, lean=-.05, pelz=1.04, stance=.14,
                    armsAbs={'L': (v(-.2, 0, .2), v(-.08, .02, .27)), 'R': (v(.2, 0, .2), v(.08, .02, .27))})
    if kind == 'throw':
        return pose({'L': (.2, .15), 'R': (-.25, .2)}, None, lean=-.14, pelz=.94,
                    armsAbs={'L': (v(-.04, -.05, .27), v(.05, -.1, .2)), 'R': (v(.04, -.05, .27), v(-.05, -.1, .2))})
    if kind == 'slide':
        # sentado sobre la cadera: una pierna estirada al balón, la otra recogida, tronco medio incorporado y un brazo de apoyo
        J = pose({'R': (.75, .0), 'L': (1.25, 1.7)}, {'L': (-1.3, .3, .6), 'R': (-.5, .6, .8)}, lean=.55, twist=-.25)
        return tilt(J, lambda p: roty(rotx(p, 1.25), .18), .24)
    if kind == 'down':
        J = pose({'L': (.1, .3), 'R': (-.15, .1)}, {'L': (2.4, .6, .5), 'R': (2.0, .9, .6)})
        return tilt(J, lambda p: rotx(p, -1.5), .15)
    if kind == 'dive':
        J = pose({'L': (.15, .2), 'R': (-.2, .35)}, None,
                 armsAbs={'L': (v(-.06, .06, .27), v(0, .04, .25)), 'R': (v(.1, .06, .26), v(.02, .04, .25))})
        return tilt(J, lambda p: roty(p, 1.4), .45)
    # ---- 3.13: remates, portero, celebraciones, regates, caídas y controles
    if kind == 'volley':     # volea: cuerpo ladeado y la pierna de golpeo horizontal
        J = pose({'R': (1.25, .12), 'L': (-.15, .35)}, {'L': (-.3, .4, .9), 'R': (.2, .4, .9)}, lean=-.1, twist=-.35, pelz=.95)
        return tilt(J, lambda p: roty(p, -.55), 1.0)
    if kind == 'bicycle':    # chilena: de espaldas en el aire, una pierna arriba golpeando
        J = pose({'R': (1.75, .1), 'L': (.95, 1.1)}, {'L': (-.5, .3, .9), 'R': (-.5, .3, .9)}, lean=.0)
        return tilt(J, lambda p: rotx(p, 1.45), 1.05)
    if kind == 'divehead':   # cabezazo en plancha: horizontal, brazos atrás
        J = pose({'L': (-.1, .15), 'R': (-.25, .35)}, {'L': (-.9, .3, .5), 'R': (-.9, .3, .5)}, lean=.0)
        return tilt(J, lambda p: rotx(p, -1.3), .8)
    if kind == 'divehigh':   # estirada alta: casi vertical en el aire, un brazo arriba del todo
        J = pose({'L': (.1, .25), 'R': (-.25, .5)}, None,
                 armsAbs={'L': (v(-.1, .04, .26), v(-.03, .03, .26)), 'R': (v(.2, .05, .1), v(.1, .05, .2))})
        return tilt(J, lambda p: roty(p, .85), 1.0)
    if kind == 'smother':    # salida a los pies: tendido de lado a ras de suelo, manos por delante
        J = pose({'L': (.5, .7), 'R': (.2, .4)}, None,
                 armsAbs={'L': (v(-.05, .2, .15), v(0, .22, .1)), 'R': (v(.08, .22, .12), v(0, .22, .08))})
        return tilt(J, lambda p: roty(p, 1.5), .24)
    if kind == 'catch':      # blocaje: rodilla al suelo y el balón abrazado
        return pose({'L': (1.3, 1.5), 'R': (.1, 1.45)}, None, lean=.5, pelz=.55, stance=.13,
                    armsAbs={'L': (v(-.08, .14, -.18), v(.15, .12, .04)), 'R': (v(.08, .14, -.18), v(-.15, .12, .04))})
    if kind == 'kneeslide':  # celebración de rodillas, brazos abiertos y cuerpo hacia atrás
        return pose({'L': (.15, 1.75), 'R': (.15, 1.75)}, None, lean=-.35, pelz=.5, stance=.16,
                    armsAbs={'L': (v(-.24, -.02, .12), v(-.2, -.02, .16)), 'R': (v(.24, -.02, .12), v(.2, -.02, .16))})
    if kind == 'plane':      # carrera de celebración con los brazos en cruz
        return pose({'L': (.55, .35), 'R': (-.45, .85)}, None, lean=.14, pelz=.93, stance=.08,
                    armsAbs={'L': (v(-.27, 0, .03), v(-.25, 0, .05)), 'R': (v(.27, 0, .03), v(.25, 0, .05))})
    if kind == 'sad':        # cabizbajo, manos en la cintura
        return pose({'L': (.03, .08), 'R': (-.03, .08)}, None, lean=.2, pelz=.94, stance=.13,
                    armsAbs={'L': (v(-.17, -.04, -.2), v(.1, .05, -.1)), 'R': (v(.17, -.04, -.2), v(-.1, .05, -.1))})
    if kind == 'stepover':   # bicicleta: una pierna pasa por encima del balón
        return pose({'R': (.75, .55), 'L': (-.12, .4)}, {'L': (.4, .7, .6), 'R': (-.3, .6, .7)}, lean=.1, twist=.5, pelz=.88, stance=.03)
    if kind == 'tumble':     # rodando por el suelo, encogido
        J = pose({'L': (1.5, 1.7), 'R': (1.2, 1.9)}, {'L': (.9, 1.4, .3), 'R': (.9, 1.4, .3)}, lean=.5)
        return tilt(J, lambda p: roty(rotx(p, -1.0), .5), .34)
    if kind == 'protest':    # protestando: brazos abiertos, palmas arriba
        return pose({'L': (.08, .1), 'R': (-.1, .15)}, None, lean=-.06, pelz=.94, stance=.14,
                    armsAbs={'L': (v(-.2, .08, -.14), v(-.16, .14, .06)), 'R': (v(.2, .08, -.14), v(.16, .14, .06))})
    if kind == 'chest':      # control con el pecho: pecho fuera, brazos atrás y abiertos
        return pose({'L': (.12, .3), 'R': (-.1, .3)}, None, lean=-.28, pelz=.92, stance=.15,
                    armsAbs={'L': (v(-.24, -.1, -.08), v(-.14, -.06, -.16)), 'R': (v(.24, -.1, -.08), v(.14, -.06, -.16))})
    if kind == 'thigh':      # control con el muslo: rodilla arriba
        return pose({'R': (1.25, 1.35), 'L': (-.03, .15)}, {'L': (-.2, .5, .8), 'R': (.1, .5, .8)}, lean=-.08, pelz=.95, stance=.09)
    if kind == 'ask':        # pide el balón con el brazo en alto
        return pose({'L': (.3, .3), 'R': (-.25, .5)}, None, lean=.08, pelz=.94, stance=.09,
                    armsAbs={'L': (v(-.05, .1, -.24), v(0, .16, -.08)), 'R': (v(.1, .04, .27), v(.03, .03, .27))})
    # ---- 3.19: fotogramas intermedios para que los gestos tengan principio y final
    if kind == 'follow':     # final del chut: la pierna sube cruzada, el cuerpo se va atrás y el brazo contrario adelante
        J = pose({'R': (1.5, .3), 'L': (-.35, .15)}, {'L': (.9, .5, .45), 'R': (-.8, .4, .7)}, lean=-.2, twist=-.6, pelz=.99)
        return tilt(J, lambda p: roty(p, -.12), 1.02)
    if kind == 'lunge':      # arranque de la entrada: se deja caer con una pierna por delante
        J = pose({'R': (.95, .1), 'L': (.35, 1.25)}, {'L': (-.5, .5, .75), 'R': (-.9, .4, .7)}, lean=.05)
        return tilt(J, lambda p: rotx(p, .62), .5)
    if kind == 'divestart':  # el portero se impulsa de lado: piernas flexionadas y brazos buscando el balón
        J = pose({'L': (.35, .9), 'R': (-.1, .35)}, None, pelz=.8,
                 armsAbs={'L': (v(-.1, .1, .2), v(.02, .08, .24)), 'R': (v(.18, .1, .16), v(.08, .08, .24))})
        return tilt(J, lambda p: roty(p, .7), .82)
    if kind == 'diveland':   # cae de costado y se queda tendido con los brazos estirados
        J = pose({'L': (.55, .9), 'R': (.1, .35)}, None,
                 armsAbs={'L': (v(-.05, .1, .26), v(.02, .08, .24)), 'R': (v(.1, .14, .24), v(.03, .1, .22))})
        return tilt(J, lambda p: roty(p, 1.52), .22)
    if kind == 'throwrel':   # saque de banda, soltando: brazos adelante y el cuerpo vencido
        return pose({'L': (.45, .2), 'R': (-.4, .45)}, None, lean=.34, pelz=.92,
                    armsAbs={'L': (v(-.06, .2, .16), v(.02, .22, .04)), 'R': (v(.06, .2, .16), v(-.02, .22, .04))})
    if kind == 'cut':        # recorte: muy bajo, apoyado en la pierna de fuera y el cuerpo ya girado hacia el otro lado
        J = pose({'L': (.6, .8), 'R': (-.45, .55)}, {'L': (-.4, .6, .85), 'R': (.5, .7, .75)}, lean=.2, twist=-.55, pelz=.83, stance=.16)
        return tilt(J, lambda p: roty(p, .3), .83)
    if kind == 'headstrike': # cabezazo: latigazo de cuello, brazos atrás y piernas recogidas
        return pose({'L': (-.45, .9), 'R': (-.25, .7)}, {'L': (-.9, .3, .6), 'R': (-.9, .3, .6)}, lean=.36, pelz=1.0, stance=.09)
    if kind == 'jockeyA':    # defensa perfilado, paso lateral abierto
        return pose({'L': (.42, .7), 'R': (.2, .55)}, {'L': (.1, .8, .7), 'R': (.25, .8, .55)}, lean=.24, twist=.18, pelz=.82, stance=.3)
    if kind == 'jockeyB':    # defensa perfilado, pies juntos entre paso y paso
        return pose({'L': (.22, .5), 'R': (.36, .62)}, {'L': (.25, .8, .5), 'R': (.1, .8, .65)}, lean=.2, twist=-.12, pelz=.87, stance=.12)
    # ---- 3.21: más fotogramas para el portero
    if kind == 'divemid':    # estirada a media altura: ya ladeado, empujando con la pierna de abajo
        J = pose({'L': (.3, .55), 'R': (-.3, .15)}, None,
                 armsAbs={'L': (v(-.08, .08, .26), v(0, .05, .25)), 'R': (v(.14, .08, .22), v(.05, .05, .25))})
        return tilt(J, lambda p: roty(p, 1.05), .66)
    if kind == 'divehighup': # despegue de la estirada alta: cuerpo aún vertical, los dos brazos arriba
        J = pose({'L': (.25, .65), 'R': (-.2, .1)}, None,
                 armsAbs={'L': (v(-.08, .04, .27), v(.02, .03, .25)), 'R': (v(.14, .05, .22), v(.06, .04, .24))})
        return tilt(J, lambda p: roty(p, .45), .98)
    if kind == 'getupside':  # se incorpora de lado, apoyado en un brazo
        J = pose({'L': (1.15, 1.35), 'R': (.7, 1.25)}, None, lean=.25,
                 armsAbs={'L': (v(-.12, .12, -.1), v(.02, .16, -.06)), 'R': (v(.16, .0, -.24), v(.04, .0, -.25))})
        return tilt(J, lambda p: roty(p, .7), .44)
    if kind == 'gkset':      # portero armado ante el tiro: muy flexionado, de puntillas y manos abiertas abajo
        return pose({'L': (.45, .85), 'R': (.45, .85)}, None, lean=.32, pelz=.79, stance=.27,
                    armsAbs={'L': (v(-.2, .08, -.14), v(-.08, .17, -.13)), 'R': (v(.2, .08, -.14), v(.08, .17, -.13))})
    if kind == 'highcatch':  # atrapa por alto: salta con una rodilla arriba y las dos manos sobre la cabeza
        return pose({'L': (-.1, .3), 'R': (.75, 1.0)}, None, lean=-.05, pelz=1.0, stance=.09,
                    armsAbs={'L': (v(-.07, .06, .27), v(.04, .04, .25)), 'R': (v(.07, .06, .27), v(-.04, .04, .25))})
    # ---- 3.23: andar, parado con vida y gestos intermedios
    if kind == 'walk': return walk(ph)
    if kind == 'passfollow': # final del pase: la pierna sigue al balón, cuerpo encima
        return pose({'R': (.85, .1), 'L': (-.22, .2)}, {'L': (-.35, .6, .5), 'R': (.35, .6, .5)}, lean=.02, twist=-.38, pelz=.93)
    if kind == 'cross':      # centro o balón largo: cuerpo echado atrás y de lado, pierna barriendo
        J = pose({'R': (1.2, .1), 'L': (-.3, .3)}, {'L': (-.6, .4, .95), 'R': (.4, .5, .6)}, lean=-.22, twist=-.5, pelz=.93)
        return tilt(J, lambda p: roty(p, -.22), .93)
    if kind == 'plant':      # frenazo: pierna de delante clavada y cuerpo atrás
        return pose({'L': (.78, .22), 'R': (-.1, .78)}, {'L': (-.5, .6, .7), 'R': (-.3, .7, .7)}, lean=-.22, pelz=.84, stance=.1)
    if kind == 'startlean':  # arrancada: cuerpo muy vencido, rodilla arriba y braceo fuerte
        return pose({'R': (.78, 1.1), 'L': (-.45, .15)}, {'L': (.7, 1.2, .1), 'R': (-.7, 1.1, .1)}, lean=.42, pelz=.88, stance=.06)
    if kind == 'headprep':   # antes del salto: se agacha con los brazos atrás
        return pose({'L': (.36, .78), 'R': (.36, .78)}, {'L': (-.7, .6, .3), 'R': (-.7, .6, .3)}, lean=.22, pelz=.8, stance=.12)
    if kind == 'trip':       # tropiezo: cae hacia delante con los brazos por delante
        J = pose({'L': (-.5, .6), 'R': (.3, .9)}, {'L': (1.6, .3, .4), 'R': (1.3, .5, .5)}, lean=.3)
        return tilt(J, lambda p: rotx(p, -.6), .74)
    if kind == 'idleB':      # parado, el peso en una pierna
        return pose({'L': (.02, .05), 'R': (.12, .32)}, {'L': (.05, .35, .25), 'R': (.12, .5, .3)}, lean=.03, twist=.1, pelz=.935, stance=.14)
    if kind == 'idleC':      # parado, manos a la cintura
        return pose({'L': (.05, .1), 'R': (-.03, .1)}, None, lean=.0, pelz=.94, stance=.14,
                    armsAbs={'L': (v(-.18, -.05, -.2), v(.1, .06, -.1)), 'R': (v(.18, -.05, -.2), v(-.1, .06, -.1))})
    if kind == 'readyB':     # en guardia, botando sobre las puntas
        return pose({'L': (.24, .5), 'R': (.24, .5)}, {'L': (.25, .85, .45), 'R': (.25, .85, .45)}, lean=.17, pelz=.885, stance=.19)
    if kind == 'celebB':     # celebración: un puño arriba y el otro abajo, saltando
        return pose({'L': (.1, .2), 'R': (.5, .9)}, None, lean=-.08, pelz=1.02, stance=.12,
                    armsAbs={'L': (v(-.12, .05, -.2), v(.05, .15, .12)), 'R': (v(.1, .03, .27), v(.0, .03, .26))})
    if kind == 'gkbowl':     # el portero saca con la mano: brazo adelante, paso largo
        return pose({'R': (.5, .2), 'L': (-.4, .4)}, None, lean=.3, twist=-.4, pelz=.9,
                    armsAbs={'L': (v(-.12, -.1, -.2), v(-.02, -.1, -.2)), 'R': (v(.08, .24, .05), v(.02, .24, -.02))})
    if kind == 'fist':       # puño al aire
        return pose({'L': (.05, .1), 'R': (-.05, .12)}, None, lean=-.06, pelz=.95, stance=.14,
                    armsAbs={'L': (v(-.1, .04, -.24), v(.03, .08, -.2)), 'R': (v(.12, .02, .26), v(-.02, .02, .26))})
    if kind == 'pokefollow': # tras meter la pierna, recupera el apoyo
        return pose({'R': (.6, .5), 'L': (-.2, .35)}, {'L': (.2, .6, .6), 'R': (-.2, .5, .6)}, lean=.12, pelz=.88)
    if kind == 'situp':      # sentado en el suelo, apoyado en las manos
        return pose({'L': (1.35, .0), 'R': (1.2, .3)}, None, lean=-.22, pelz=.3, stance=.12,
                    armsAbs={'L': (v(-.14, -.14, -.2), v(-.02, -.1, -.2)), 'R': (v(.14, -.14, -.2), v(.02, -.1, -.2))})
    # ---- 3.26: más gestos para el portero
    if kind == 'gkstep':     # paso lateral del portero en cuatro tiempos: abierto, cerrando, pies juntos con saltito, abriendo
        i = int(ph)
        st, pz, ln, op = [(.34, .8, .28, 0), (.2, .86, .24, .03), (.08, .91, .2, .06), (.22, .84, .26, .02)][i]
        return pose({'L': (.42 - op, .78 - op*3), 'R': (.42 - op, .78 - op*3)}, None, lean=ln, pelz=pz, stance=st,
                    armsAbs={'L': (v(-.16 - op, .1, -.18), v(-.05, .2, -.02 + op)), 'R': (v(.16 + op, .1, -.18), v(.05, .2, -.02 + op))})
    if kind == 'divelow':    # estirada a ras de suelo: tendido del todo, manos abajo
        J = pose({'L': (.45, .5), 'R': (-.35, .2)}, None,
                 armsAbs={'L': (v(-.04, .08, .27), v(0, .06, .25)), 'R': (v(.08, .1, .26), v(.02, .06, .25))})
        return tilt(J, lambda p: roty(p, 1.64), .3)
    if kind == 'divetip':    # estirada alta a mano cambiada: un brazo estirado del todo, el otro abajo, cuerpo arqueado
        J = pose({'L': (.2, .4), 'R': (-.4, .3)}, None, lean=-.1,
                 armsAbs={'L': (v(-.05, .02, .28), v(-.02, .02, .27)), 'R': (v(.22, .0, -.12), v(.1, .02, -.2))})
        return tilt(J, lambda p: roty(p, 1.0), 1.08)
    if kind == 'footsave':   # parada con el pie: saca la pierna de lado, abajo
        J = pose({'L': (.2, .7), 'R': (0, .05)}, None, lean=.1, pelz=.64, stance=.12,
                 armsAbs={'L': (v(-.2, .05, -.16), v(-.1, .12, -.1)), 'R': (v(.22, .05, -.1), v(.14, .1, -.12))})
        hp = J['hipR']
        for k in ('kneeR', 'ankleR', 'toeR'): J[k] = hp + roty(J[k] - hp, FOOT_A)
        return J
    if kind == 'gkground':   # en el suelo, de costado, abrazado al balón
        J = pose({'L': (.9, 1.1), 'R': (.6, .9)}, None, lean=.3,
                 armsAbs={'L': (v(-.06, .16, -.16), v(.12, .12, .02)), 'R': (v(.06, .16, -.16), v(-.12, .12, .02))})
        return tilt(J, lambda p: roty(p, 1.5), .22)
    if kind == 'gkrise':     # se levanta con el balón al pecho, una rodilla aún en tierra
        return pose({'L': (1.3, 1.5), 'R': (.1, 1.45)}, None, lean=.12, pelz=.55, stance=.13,
                    armsAbs={'L': (v(-.08, .12, -.2), v(.16, .14, .06)), 'R': (v(.08, .12, -.2), v(-.16, .14, .06))})
    if kind == 'gkscoop':    # recoge un balón raso: se dobla con las dos manos abajo
        return pose({'L': (.75, .95), 'R': (.25, .95)}, None, lean=.85, pelz=.62, stance=.14,
                    armsAbs={'L': (v(-.08, .12, -.24), v(.05, .1, -.22)), 'R': (v(.08, .12, -.24), v(-.05, .1, -.22))})
    if kind == 'punt':       # saque de volea: la pierna arriba del todo, cuerpo atrás
        return pose({'R': (1.6, .05), 'L': (-.2, .2)}, {'L': (-.6, .4, .9), 'R': (.5, .4, .7)}, lean=-.25, twist=-.3, pelz=1.0)
    if kind == 'gkpoint':    # ordena a la defensa: un brazo señalando y la otra mano junto a la boca
        return pose({'L': (.06, .15), 'R': (-.04, .15)}, None, lean=.05, pelz=.93, stance=.16,
                    armsAbs={'L': (v(-.1, .1, .1), v(.08, .1, .14)), 'R': (v(.22, .12, .02), v(.2, .14, .03))})
    if kind == 'gkbeaten':   # batido: de rodillas, sentado sobre los talones y cabizbajo
        return pose({'L': (.2, 1.9), 'R': (.2, 1.9)}, None, lean=.38, pelz=.42, stance=.14,
                    armsAbs={'L': (v(-.05, .1, -.24), v(.03, .14, -.14)), 'R': (v(.05, .1, -.24), v(-.03, .14, -.14))})
    if kind == 'gkwave':     # con el balón bajo un brazo, manda subir al equipo con el otro
        return pose({'L': (.05, .12), 'R': (-.05, .12)}, None, lean=.03, pelz=.94, stance=.14,
                    armsAbs={'L': (v(-.08, .12, -.2), v(.16, .14, .06)), 'R': (v(.14, .12, .16), v(.04, .14, .2))})
    if kind.endswith('+'): return frameJoints(kind[:-1], ph)     # la misma pose, girada media dirección (ver players)
    raise ValueError(kind)

FRAMES = [('idle', 0)] + [('run', i/16*2*math.pi) for i in range(12)] + [('jog', i/12*2*math.pi) for i in range(8)] + \
         [('windup', 0), ('strike', 0), ('slide', 0), ('down', 0), ('dive', 0), ('celebrate', 0), ('throw', 0),
          ('ready', 0), ('jump', 0), ('pass', 0), ('rue', 0), ('trap', 0), ('kneel', 0), ('hold', 0), ('shield', 0), ('poke', 0), ('punch', 0), ('tussle', 0), ('card', 0),
          ('volley', 0), ('bicycle', 0), ('divehead', 0), ('divehigh', 0), ('smother', 0), ('catch', 0), ('kneeslide', 0), ('plane', 0),
          ('sad', 0), ('stepover', 0), ('tumble', 0), ('protest', 0), ('chest', 0), ('thigh', 0), ('ask', 0),
          ('follow', 0), ('lunge', 0), ('divestart', 0), ('diveland', 0), ('throwrel', 0), ('cut', 0), ('headstrike', 0), ('jockeyA', 0), ('jockeyB', 0)] + \
         [('idle+', 0)] + [('run+', i/16*2*math.pi) for i in range(12)] + [('jog+', i/12*2*math.pi) for i in range(8)] + \
         [('divemid', 0), ('divehighup', 0), ('getupside', 0), ('gkset', 0), ('highcatch', 0),
          ('passfollow', 0), ('cross', 0), ('plant', 0), ('startlean', 0), ('headprep', 0), ('trip', 0)] + \
         [('run', i/16*2*math.pi) for i in range(12, 16)] + [('jog', i/12*2*math.pi) for i in range(8, 12)] + \
         [('run+', i/16*2*math.pi) for i in range(12, 16)] + [('jog+', i/12*2*math.pi) for i in range(8, 12)] + \
         [('walk', i/8*2*math.pi) for i in range(8)] + \
         [('idleB', 0), ('idleC', 0), ('readyB', 0), ('celebB', 0), ('gkbowl', 0), ('fist', 0), ('pokefollow', 0), ('situp', 0)] + \
         [('gkstep', i) for i in range(4)] + [('divelow', 0), ('divetip', 0), ('footsave', 0), ('gkground', 0), ('gkrise', 0), ('gkscoop', 0),
          ('punt', 0), ('gkpoint', 0), ('gkbeaten', 0), ('gkwave', 0)]
# 3.26: quinto bloque (128-159) con gestos del portero: 128-131 paso lateral, 132 ras de suelo, 133 mano cambiada, 134 pie, 135 en el suelo con balón,
# 136 se levanta con balón, 137 recoge raso, 138 volea, 139 ordena, 140 batido, 141 manda subir
# 3.23: cuarto bloque (96-127). La carrera tiene 16 fotogramas (1-12 y 96-99) y el trote 12 (13-20 y 100-103); sus medias direcciones, 65-76 + 104-107 y 77-84 + 108-111

# 3.21: tercer bloque (64-95). 64-84 = parado, carrera y trote girados 22,5 grados: con ellos el desplazamiento tiene 16 direcciones

def heading(J, ang):
    return {k: rotz(p, ang) for k, p in J.items()}

# ---------------------------------------------------------------- modelo
def build(J):
    P = []   # ('cap', a, b, r, mat, kind) / ('ell', c, R, mat, kind)   kind: 1 tronco, 2 cabeza, 3 manga
    up = J['chest'] - J['pelvis']; up /= np.linalg.norm(up)
    lat = J['hipR'] - J['hipL']; lat /= np.linalg.norm(lat)
    fwd = np.cross(up, lat); fwd /= np.linalg.norm(fwd)
    lat = np.cross(fwd, up)
    slat = J['shR'] - J['shL']; slat /= np.linalg.norm(slat)
    def cap(a, b, r, mat, kind=0): P.append(('cap', a, b, r, mat, kind))
    def ell(c, ax, ay, az, mat, kind=0): P.append(('ell', c, np.stack([ax, ay, az], axis=1), mat, kind))
    for sd in 'LR':
        h, k, a, t = J['hip'+sd], J['knee'+sd], J['ankle'+sd], J['toe'+sd]
        cap(h, h*.42 + k*.58, .105, 'shorts')
        cap(h, k, .088, 'skin')
        cap(k, k*.82 + a*.18, .078, 'skin')
        cap(k*.82 + a*.18, a, .075, 'socks')
        cap(a + (a - t)*.2, t, .062, 'boots')
    pel = J['pelvis']
    ell(pel + up*.03, lat*.2, fwd*.135, up*.14, 'shorts')
    ell(pel + up*.26, lat*.195, fwd*.135, up*.2, 'shirt', 1)
    ell(J['chest'] - up*.01, slat*.25, np.cross(up, slat)*.145, up*.125, 'shirt', 1)
    cap(J['chest'] + up*.05, J['neck'] + up*.02, .062, 'skin')
    for sd in 'LR':
        sh, e, hd = J['sh'+sd], J['elbow'+sd], J['hand'+sd]
        cap(sh, sh*.4 + e*.6, .07, 'shirt', 3)
        cap(sh*.4 + e*.6, e, .056, 'skin')
        cap(e, hd, .05, 'skin')
        P.append(('ell', hd, np.eye(3)*.06, 'hands', 0))
    h = J['head']
    hf = np.cross(up, slat*.5 + lat*.5); hf /= np.linalg.norm(hf)
    hl = np.cross(hf, up)
    # 3.21: cabeza un 6 % mayor y pelo con volumen (casquete que sobresale por arriba y por detrás, y flequillo)
    ell(h, hl*.159, hf*.171, up*.177, 'skin', 2)
    cap(h + hf*.138 - up*.02, h + hf*.164 - up*.04, .025, 'skin')
    for sg in (-1, 1): cap(h + hl*.15*sg - up*.01, h + hl*.157*sg - up*.03, .029, 'skin')
    ell(h + up*.036 - hf*.03, hl*.168, hf*.174, up*.17, 'hair', 0)
    ell(h + up*.125 + hf*.085, hl*.118, hf*.075, up*.058, 'hair', 0)
    return P, dict(pelvis=pel, up=up, lat=lat, head=h, fwd=fwd, hf=hf)

# ---------------------------------------------------------------- trazado de rayos
def trace(P, O, D, normals=True):
    shp = O.shape[:-1]
    tbuf = np.full(shp, 1e9)
    nrm = np.zeros(shp + (3,)) if normals else None
    pid = np.full(shp, -1, dtype=int)
    for i, pr in enumerate(P):
        if pr[0] == 'cap':
            _, a, b, r = pr[:4]
            ba = b - a; oa = O - a
            baba = ba @ ba; bard = ba @ D; baoa = oa @ ba; rdoa = oa @ D; oaoa = (oa*oa).sum(-1)
            A = baba - bard*bard
            B = baba*rdoa - baoa*bard
            C = baba*oaoa - baoa*baoa - r*r*baba
            hd = B*B - A*C
            with np.errstate(invalid='ignore', divide='ignore'):
                tt = (-B - np.sqrt(np.maximum(hd, 0)))/A
                y = baoa + tt*bard
                body = (hd >= 0) & (y > 0) & (y < baba)
                t = np.where(body, tt, 1e9)
                for cc in (a, b):
                    oc = O - cc
                    bb = oc @ D
                    h2 = bb*bb - ((oc*oc).sum(-1) - r*r)
                    t2 = -bb - np.sqrt(np.maximum(h2, 0))
                    t = np.where((h2 >= 0) & ~body & (t2 < t), t2, t)
            t = np.where(t > 1e-4, t, 1e9)
            better = t < tbuf
            if normals:
                p = O + t[..., None]*D
                q = p - a
                hh = np.clip((q @ ba)/baba, 0, 1)
                n = (q - hh[..., None]*ba)/r
        else:
            _, c, R = pr[:3]
            Ri = np.linalg.inv(R)
            oc = (O - c) @ Ri.T
            dd = Ri @ D
            aa = dd @ dd; bb = oc @ dd; cc2 = (oc*oc).sum(-1) - 1
            h2 = bb*bb - aa*cc2
            t = np.where(h2 >= 0, (-bb - np.sqrt(np.maximum(h2, 0)))/aa, 1e9)
            t = np.where(t > 1e-4, t, 1e9)
            better = t < tbuf
            if normals:
                p = O + t[..., None]*D
                n = ((p - c) @ Ri.T) @ Ri
        tbuf = np.where(better, t, tbuf)
        if normals:
            nl = np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
            nrm = np.where(better[..., None], n/nl, nrm)
        pid = np.where(better, i, pid)
    return tbuf, nrm, pid

def render(P, F, full=True):
    xs = (np.arange(N) + .5)/SS - CELL/2
    U, V = np.meshgrid(xs/PXM, -xs/PXM)
    O = U[..., None]*np.array([1.0, 0, 0]) + (V + GROUND_OFF)[..., None]*SUP - DIR*20
    t, nrm, pid = trace(P, O, DIR)
    hit = pid >= 0
    pos = O + np.where(hit, t, 0)[..., None]*DIR
    if not full:
        wrap = np.clip((nrm @ LIGHT + .3)/1.3, 0, 1)
        ao = .72 + .28*np.clip(pos[..., 2]/1.7, 0, 1)
        return dict(hit=hit, pos=pos, pid=pid, t=t, O=O, shade=np.clip((.46 + .74*wrap)*ao, 0, 1))
    # sombras propias (un brazo sobre el cuerpo, la cabeza sobre los hombros)
    ts, _, ps = trace(P, pos + nrm*.012, LIGHT, normals=False)
    lit = np.where(ps >= 0, .35, 1.0)
    wrap = np.clip((nrm @ LIGHT + .3)/1.3, 0, 1)
    rim = np.clip(1 - np.abs(nrm @ (-DIR)), 0, 1)**3*.22
    ao = .72 + .28*np.clip(pos[..., 2]/1.7, 0, 1)
    shade = np.clip((.46 + .74*wrap*lit)*ao + rim, 0, 1)
    spec = np.clip(nrm @ HALF, 0, 1)**30*.5*lit
    # mechones: vetas finas a lo largo de la cabeza sobre todo lo que sea pelo
    hm = np.array([pr[-2] == 'hair' for pr in P] + [False])[pid]
    rel = pos - F['head']
    strand = 1 + .16*np.sin((rel @ np.cross(F['hf'], F['up']))*150 + np.sin((rel @ F['hf'])*40)*1.5)
    shade = np.where(hm, np.clip(shade*strand, 0, 1), shade)
    # sombra proyectada en el suelo
    G = O + DIR*(O[..., 2:3]/-DIR[2])
    tg, _, pg = trace(P, G, LIGHT, normals=False)
    shadow = (pg >= 0) & ~hit
    return dict(hit=hit, pos=pos, pid=pid, shade=shade, spec=spec, shadow=shadow, t=t, O=O)

def materials(P, F, geo, pattern):
    pos, pid = geo['pos'], geo['pid']
    mats = np.array([pr[-2] for pr in P] + ['none'])
    kinds = np.array([pr[-1] for pr in P] + [0])
    m = mats[pid]; k = kinds[pid]
    rel = pos - F['head']
    a_up = rel @ F['up']; a_fw = rel @ F['hf']
    hairm = (k == 2) & ((a_up > .045) | (a_fw < -.03)) & ~((a_fw > .1) & (a_up < .1))
    m = np.where(hairm, 'hair', m)
    rel = pos - F['pelvis']
    u = rel @ F['lat']; w = rel @ F['up']; fz = rel @ F['fwd']
    tor = (k == 1)
    if pattern == 'stripes': sec = tor & (np.floor((u + .5)/.09).astype(int) % 2 == 1)
    elif pattern == 'band': sec = tor & (np.abs(w - .3) < .07)
    elif pattern == 'sash': sec = tor & (np.abs(u*np.sign(fz + 1e-6) + (w - .3)*.9) < .075)
    else: sec = (tor & (w > .47) & (np.abs(u) < .1))
    m = np.where(sec, 'shirt2', m)
    return m

def down(a):
    return a.reshape(CELL, SS, CELL, SS).mean(axis=(1, 3))

def fill(sh, c):
    """Extiende la luz a los píxeles vacíos vecinos para que el filtrado no oscurezca los bordes."""
    im = Image.fromarray((np.clip(sh, 0, 1)*255).astype(np.uint8))
    for _ in range(2):
        dil = np.asarray(im.filter(ImageFilter.MaxFilter(3)))
        cur = np.asarray(im)
        im = Image.fromarray(np.where(c > 0, (np.clip(sh, 0, 1)*255).astype(np.uint8), np.maximum(cur, dil)))
    return np.asarray(im)/255.0

def layers(geo, m):
    hit, shade = geo['hit'], geo['shade']
    out = {}
    for mat in MATS:
        cov = (m == mat) & hit
        c = down(cov.astype(float))
        sh = down(np.where(cov, shade, 0))
        sh = np.where(c > 0, sh/np.maximum(c, 1e-6), 0)
        out[mat] = (fill(sh, c), c)
    return out

def common(geo):
    out = {}
    tot = down(geo['hit'].astype(float))
    out['spec'] = (np.ones_like(tot), np.clip(down(np.where(geo['hit'], geo['spec'], 0)), 0, 1))
    sil = Image.fromarray((tot*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.6))
    out['outline'] = (np.zeros_like(tot), np.asarray(sil)/255.0)
    shd = Image.fromarray((down(geo['shadow'].astype(float))*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
    out['shadow'] = (np.zeros_like(tot), np.asarray(shd)/255.0)
    return out

# ---------------------------------------------------------------- peinados, barba y cinta (capas que se pintan encima)
EXTRAS = ['afro', 'long', 'tail', 'bun', 'beard', 'band']
PACK2 = [('afro', 'long'), ('tail', 'bun'), ('beard', 'band'), ('quiff', 'fade')]
def extras(P, F, geo):
    h, up, hf = F['head'], F['up'], F['hf']
    hl = np.cross(hf, up)
    O, tb = geo['O'], geo['t']
    out = {}
    def addon(prims, keep=None, curl=False, strands=False):
        t, nrm, pid = trace(prims, O, DIR)
        vis = (pid >= 0) & (t < tb + 1e-4)
        pos = O + np.where(vis, t, 0)[..., None]*DIR
        if keep is not None:
            rel = pos - h
            vis &= keep(rel @ up, rel @ hf, rel @ hl)
        wrap = np.clip((nrm @ LIGHT + .3)/1.3, 0, 1)
        rim = np.clip(1 - np.abs(nrm @ (-DIR)), 0, 1)**3*.22
        ao = .72 + .28*np.clip(pos[..., 2]/1.7, 0, 1)
        shade = np.clip((.46 + .74*wrap)*ao + rim, 0, 1)
        if curl:
            rel = pos - h
            shade = np.clip(shade*(1 + .2*np.sin((rel @ hl)*95)*np.sin((rel @ up)*95 + (rel @ hf)*70)), 0, 1)
        if strands:
            rel = pos - h
            shade = np.clip(shade*(1 + .17*np.sin((rel @ hl)*150 + np.sin((rel @ up)*45)*1.5)), 0, 1)
        c = down(vis.astype(float))
        sh = down(np.where(vis, shade, 0))
        sh = np.where(c > 0, sh/np.maximum(c, 1e-6), 0)
        return fill(sh, c), c
    def E(c, rl, rf, ru): return ('ell', c, np.stack([hl*rl, hf*rf, up*ru], axis=1), 'hair', 0)
    def C(a, b, r): return ('cap', a, b, r, 'hair', 0)
    face = lambda u, f, l: ~((f > .07) & (u < .075))
    out['afro'] = addon([E(h + up*.06 - hf*.015, .228, .232, .212)], lambda u, f, l: ~((f > .08) & (u < .08)), curl=True)
    # melena: casco con raya, caída por la nuca hasta los hombros y mechones a los lados de la cara
    out['long'] = addon([E(h + up*.035 - hf*.022, .183, .192, .188), C(h - hf*.085 - up*.02, h - hf*.13 - up*.23, .128),
                         C(h + hl*.11 - hf*.03 - up*.04, h + hl*.135 - hf*.07 - up*.23, .062), C(h - hl*.11 - hf*.03 - up*.04, h - hl*.135 - hf*.07 - up*.23, .062),
                         C(h - hf*.13 - up*.2, h - hf*.12 - up*.27, .1)],
                        lambda u, f, l: ~((f > .06) & (u < .095)), strands=True)
    # coleta: goma, arranque grueso y cola que cae afinándose
    out['tail'] = addon([E(h - hf*.165 + up*.07, .05, .05, .05), C(h - hf*.17 + up*.07, h - hf*.27 - up*.0, .058),
                         C(h - hf*.27 - up*.0, h - hf*.3 - up*.14, .05), C(h - hf*.3 - up*.14, h - hf*.29 - up*.24, .034)], strands=True)
    # moño alto, con su base
    out['bun'] = addon([E(h - hf*.09 + up*.19, .095, .095, .085), E(h - hf*.07 + up*.15, .11, .11, .05)], curl=True)
    # barba y cinta: zonas de la propia cabeza
    pos, pid = geo['pos'], geo['pid']
    kinds = np.array([pr[-1] for pr in P] + [0])
    rel = pos - h
    u, f = rel @ up, rel @ hf
    head = (kinds[pid] == 2) & geo['hit']
    hairp = np.array([pr[-2] == 'hair' for pr in P] + [False])[pid] & geo['hit']
    for name, mask in (('beard', head & (u < -.005) & (f > -.03) & ~((u > -.05) & (f > .116))), ('band', (head | hairp) & (np.abs(u - .066) < .025))):
        c = down(mask.astype(float))
        sh = down(np.where(mask, geo['shade'], 0))
        sh = np.where(c > 0, sh/np.maximum(c, 1e-6), 0)
        out[name] = (fill(sh, c), c)
    return out

def dorsal(F):
    # dónde cae el dorsal: centro de la espalda, ejes del texto en pantalla y cuánto mira la espalda a la cámara
    X = np.array([1.0, 0, 0])
    c = F['pelvis'] + F['up']*.34 - F['fwd']*.15
    pr = lambda q: (q @ X*PXM, -(q @ SUP)*PXM)
    cx, cy = pr(c); ex = pr(F['lat']); ey = pr(-F['up'])
    return cx, cy, ex[0], ex[1], ey[0], ey[1], float(F['fwd'] @ DIR)

WRAP = 32
# SOLO=57,60 dibuja solo esas poses; DIRS=0,1 solo esas direcciones (para repartir el trabajo en varios procesos)
SOLO = set(int(x) for x in os.environ.get('SOLO', '').split(',') if x)
DIRS = set(int(x) for x in os.environ.get('DIRS', '').split(',') if x)
def players(OUT, only_extras=False, start=0):
    nF = len(FRAMES)
    sheets = {}
    def put(key, di, fi, sh, a):
        # la hoja se parte en bloques de WRAP poses para no pasar de 4096 px de ancho
        if key not in sheets: sheets[key] = np.zeros((CELL*NDIR*((nF + WRAP - 1)//WRAP), CELL*min(nF, WRAP), 2), dtype=np.uint8)
        r, c = di + NDIR*(fi//WRAP), fi % WRAP
        cell = sheets[key][r*CELL:(r + 1)*CELL, c*CELL:(c + 1)*CELL]
        cell[..., 0] = (np.clip(sh, 0, 1)*255).astype(np.uint8)
        cell[..., 1] = (np.clip(a, 0, 1)*255).astype(np.uint8)
    meta = {}
    for di in range(NDIR):
        for fi, (kind, ph) in enumerate(FRAMES):
            J = heading(frameJoints(kind, ph), -(di + (.5 if kind.endswith('+') else 0))*2*math.pi/NDIR)
            P, F = build(J)
            if fi < start or (SOLO and fi not in SOLO) or (DIRS and di not in DIRS):
                meta.setdefault(di, []).append(dorsal(F)); continue
            geo = render(P, F, full=not only_extras)
            for name, (sh, a) in extras(P, F, geo).items(): put(name, di, fi, sh, a)
            meta.setdefault(di, []).append(dorsal(F))
            if only_extras: continue
            for name, (sh, a) in common(geo).items(): put(name, di, fi, sh, a)
            for pat in PATTERNS:
                L = layers(geo, materials(P, F, geo, pat))
                if pat == 'solid':
                    for name in MATS:
                        if name in ('shirt', 'shirt2'): continue
                        put(name, di, fi, *L[name])
                    # la camiseta entera (incluida la segunda zona) vale para todos los patrones
                    (s1, a1), (s2, a2) = L['shirt'], L['shirt2']
                    tot = a1 + a2
                    put('shirt', di, fi, np.where(tot > 0, (s1*a1 + s2*a2)/np.maximum(tot, 1e-6), np.maximum(s1, s2)), tot)
                put('shirt2_' + pat, di, fi, *L['shirt2'])
        print('dir', di, flush=True)
    if start > 0 or SOLO or DIRS:
        # solo las poses nuevas: se pegan sobre las hojas que ya había (misma anchura; la hoja crece hacia abajo por bloques)
        for i, (a, b) in enumerate(list(PACK) + list(PACK2)):
            old = np.asarray(Image.open(os.path.join(OUT, 'jug%d.png' % i)).convert('RGBA'))
            for k, name in enumerate((a, b)):
                keep = np.zeros(sheets[name].shape[:2], dtype=bool)
                for fi in range(nF):
                    for di in range(NDIR):
                        if fi < start or (SOLO and fi not in SOLO) or (DIRS and di not in DIRS):
                            r0, c0 = di + NDIR*(fi//WRAP), fi % WRAP
                            keep[r0*CELL:(r0 + 1)*CELL, c0*CELL:(c0 + 1)*CELL] = True
                hh, ww = min(old.shape[0], keep.shape[0]), min(old.shape[1], keep.shape[1])
                sub = sheets[name][:hh, :ww]
                sub[keep[:hh, :ww]] = old[:hh, :ww, k*2:k*2 + 2][keep[:hh, :ww]]
    for i, (a, b) in enumerate(PACK2):
        img = np.concatenate([sheets[a], sheets[b]], axis=2)
        Image.fromarray(img, 'RGBA').save(os.path.join(OUT, 'jug%d.png' % (7 + i)))
    with open(os.path.join(OUT, 'dorsal.lua'), 'w') as fh:
        fh.write('-- generado por sprites.py: por dirección y pose, {x, y, exx, exy, eyx, eyy, visible}\nreturn {\n')
        for di in range(NDIR):
            fh.write(' {' + ', '.join('{%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.2f}' % m for m in meta[di]) + '},\n')
        fh.write('}\n')
    if only_extras: return
    for i, (a, b) in enumerate(PACK):
        img = np.concatenate([sheets[a], sheets[b]], axis=2)
        Image.fromarray(img, 'RGBA').save(os.path.join(OUT, 'jug%d.png' % i))

# ---------------------------------------------------------------- balón que rueda
def ball(OUT):
    size, nf, ss = 48, 16, 4
    n = size*ss
    xs = (np.arange(n) + .5)/n*2 - 1
    X, Y = np.meshgrid(xs*1.06, -xs*1.06)
    d2 = 1 - X*X - Y*Y
    hit = d2 > 0
    Z = np.sqrt(np.maximum(d2, 0))
    phi = (1 + 5**.5)/2
    ico = [v(0, a, b*phi) for a in (-1, 1) for b in (-1, 1)] + [v(a, b*phi, 0) for a in (-1, 1) for b in (-1, 1)] + \
          [v(a*phi, 0, b) for a in (-1, 1) for b in (-1, 1)]
    ico = [rotx(roty(c/np.linalg.norm(c), .4), .3) for c in ico]
    def ds(a): return a.reshape(size, ss, size, ss).mean(axis=(1, 3))
    sheet = np.zeros((size, size*nf, 4), dtype=np.uint8)
    for f in range(nf):
        ang = f/nf*2*math.pi
        dark = np.zeros_like(X, dtype=bool)
        seam = np.zeros_like(X, dtype=bool)
        for c in ico:
            c = rotx(c, -ang)        # rueda hacia "arriba" del sprite
            dot = X*c[0] + Y*c[1] + Z*c[2]
            dark |= dot > .925
            seam |= (dot > .895) & (dot <= .925)
        col = np.where(dark, .13, np.where(seam, .62, .98))
        a = ds(hit.astype(float))
        c = ds(np.where(hit, col, 0)); c = np.where(a > 0, c/np.maximum(a, 1e-6), 1)
        cell = sheet[:, f*size:(f + 1)*size]
        for i in range(3): cell[..., i] = (np.clip(c, 0, 1)*255).astype(np.uint8)
        cell[..., 3] = (a*255).astype(np.uint8)
    Image.fromarray(sheet, 'RGBA').save(os.path.join(OUT, 'balon.png'))
    # luz del balón: oscurece (alfa) y brillo aparte
    L = v(-.5, .28, .82); L /= np.linalg.norm(L)       # en pantalla: arriba a la izquierda
    lam = np.clip((X*L[0] + Y*L[1] + Z*L[2] + .25)/1.25, 0, 1)
    darkk = np.clip(1 - (.4 + .65*lam), 0, 1)
    H = L + v(0, 0, 1); H /= np.linalg.norm(H)
    sp = np.clip(X*H[0] + Y*H[1] + Z*H[2], 0, 1)**40
    a = ds(hit.astype(float))
    img = np.zeros((size, size*2, 4), dtype=np.uint8)
    img[:, :size, 3] = (ds(np.where(hit, darkk, 0))*255).astype(np.uint8)
    img[:, size:, :3] = 255
    img[:, size:, 3] = (ds(np.where(hit, sp, 0))*255*.9).astype(np.uint8)
    Image.fromarray(img, 'RGBA').save(os.path.join(OUT, 'balon_luz.png'))

# ---------------------------------------------------------------- césped
def grass(OUT, HL=50.0, HW=32.0):
    """Césped: una baldosa de grano y briznas que se repite, y una capa de todo el campo con el desgaste
    (bocas de gol, puntos de penalti, centro, bandas) y manchas claras y oscuras de riego."""
    n = 256
    rng = np.random.default_rng(3)
    def noise(scale, stretch=1.0, shape=(n, n)):
        h, w = shape
        f = np.fft.fft2(rng.standard_normal((h, w)))
        fx = np.fft.fftfreq(w)[None, :]*stretch*(w/n); fy = np.fft.fftfreq(h)[:, None]*(h/n)
        k = np.exp(-(fx*fx + fy*fy)*(scale*scale)*20)
        r = np.real(np.fft.ifft2(f*k))
        return r/np.abs(r).max()
    # baldosa: briznas finas a lo largo, grano y matas
    t = noise(14)*.35 + noise(4)*.3 + noise(.9, .22)*.55 + noise(.45, .5)*.3
    t = np.clip(t, -1, 1)
    img = np.zeros((n, n, 4), dtype=np.uint8)
    img[..., :3] = np.where(t[..., None] > 0, 255, 0)
    img[..., 3] = (np.abs(t)*255*.2).astype(np.uint8)
    Image.fromarray(img, 'RGBA').save(os.path.join(OUT, 'cesped.png'))
    # desgaste de todo el campo
    w, h = 640, int(640*HW/HL)
    X = (np.arange(w)[None, :] + .5)/w*2*HL - HL
    Y = (np.arange(h)[:, None] + .5)/h*2*HW - HW
    def blob(cx, cy, sx, sy): return np.exp(-(((X - cx)/sx)**2 + ((Y - cy)/sy)**2))
    wear = np.zeros((h, w))
    for s in (-1, 1):
        wear += blob(s*(HL - 2.2), 0, 3.2, 4.6)*.55 + blob(s*(HL - 11), 0, 1.1, 1.1)*.35
        wear += blob(s*(HL - 9), 0, 6, 9)*.12
        wear += np.exp(-((np.abs(Y) - (HW - 1.2))/1.6)**2)*.07          # bandas, donde corren los jueces de línea
    wear += blob(0, 0, 2.2, 2.2)*.3 + blob(0, 0, 9, 9)*.07
    edge = noise(5, shape=(h, w))*.5 + noise(1.5, shape=(h, w))*.5
    wear = np.clip(wear*(1 + edge*.9) - .03, 0, .6)
    mott = noise(26, shape=(h, w))*.075 + noise(9, shape=(h, w))*.035
    a = wear + np.abs(mott)
    brown = np.array([168, 150, 92.0])
    mc = np.where(mott[..., None] > 0, 235.0, 10.0)
    rgb = (brown[None, None, :]*wear[..., None] + mc*np.abs(mott)[..., None])/np.maximum(a, 1e-6)[..., None]
    out = np.zeros((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    out[..., 3] = np.clip(a*255, 0, 255).astype(np.uint8)
    Image.fromarray(out, 'RGBA').save(os.path.join(OUT, 'desgaste.png'))

def main():
    OUT = sys.argv[1] if len(sys.argv) > 1 else 'sprites'
    os.makedirs(OUT, exist_ok=True)
    if len(sys.argv) > 2 and sys.argv[2] == 'extras': players(OUT, True); return
    if len(sys.argv) > 3 and sys.argv[2] == 'desde': players(OUT, False, int(sys.argv[3])); return   # solo las poses desde esa (OUT debe tener ya las hojas)      # solo peinados, barba, cinta y dorsal
    grass(OUT); ball(OUT)
    if len(sys.argv) > 2 and sys.argv[2] == 'rapido': return
    players(OUT)

if __name__ == '__main__':
    main()
