"""Utilidades de Blender (módulo bpy) para dibujar las piezas de Bigotes. 1 unidad = 1 casilla (16 unidades del juego)."""
import bpy, math, random, os, time
import numpy as np, cv2
from mathutils import Vector, Matrix, Euler
PPT = 96                      # píxeles por casilla
TILT = math.radians(12)       # la cámara mira un poco desde arriba: se ven las repisas
TMP = os.environ.get('TMPR', '/tmp/r'); os.makedirs(TMP, exist_ok=True)

def reset(samples=48):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'; s.cycles.samples = samples; s.cycles.use_denoising = True
    s.cycles.max_bounces = 4; s.cycles.diffuse_bounces = 2; s.cycles.glossy_bounces = 2; s.cycles.transparent_max_bounces = 8
    s.cycles.use_adaptive_sampling = True; s.cycles.adaptive_threshold = .03
    s.render.film_transparent = True; s.render.threads_mode = 'AUTO'; s.render.use_persistent_data = True
    s.view_settings.view_transform = 'Khronos PBR Neutral'
    s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); s.collection.objects.link(cam); s.camera = cam
    cam.data.type = 'ORTHO'; cam.data.clip_end = 500
    return s

CMAP = {}  # cambios de color para sacar variantes de un personaje
def hexc(h, k=1):
    h = CMAP.get(h, h)
    c = [int(h[i:i+2], 16)/255 for i in (1, 3, 5)]
    return tuple((x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4)*k for x in c)+(1,)

def world(col='#7f8fc0', k=.6):
    n = bpy.context.scene.world.node_tree.nodes.get('Background') or bpy.context.scene.world.node_tree.nodes.new('ShaderNodeBackground')
    n.inputs[0].default_value = hexc(col); n.inputs[1].default_value = k
def sun(rot, col='#ffffff', k=3, ang=.15):
    l = bpy.data.lights.new('sun', 'SUN'); l.energy = k; l.color = hexc(col)[:3]; l.angle = ang
    o = bpy.data.objects.new('sun', l); o.rotation_euler = [math.radians(a) for a in rot]; bpy.context.scene.collection.objects.link(o); return o
def rig(key=2.6, fill=.75, rim=2.4):
    """Luz neutra de estudio: clave arriba a la izquierda, relleno azulado y contraluz frío. El juego la tiñe luego."""
    world('#9fb0dc', fill)
    sun((48, 0, -38), '#fff2e0', key, .25)
    sun((-62, 0, 25), '#bcd0ff', rim, .2)

# ------------------------------------------------------------------ materiales
class N:
    def __init__(self, name):
        self.m = bpy.data.materials.new(name); self.m.use_nodes = True; self.t = self.m.node_tree; self.t.nodes.clear()
    def n(self, kind, props=None, **ins):
        x = self.t.nodes.new('ShaderNode'+kind)
        for k, v in (props or {}).items(): setattr(x, k, v)
        for k, v in ins.items():
            k = k.replace('_', ' ')
            s = x.inputs[int(k[1:])] if k[0] == 'i' and k[1:].isdigit() else x.inputs[k]
            if hasattr(v, 'is_output'): self.t.links.new(v, s)
            else: s.default_value = v
        return x
    def ramp(self, fac, stops, interp='LINEAR'):
        r = self.t.nodes.new('ShaderNodeValToRGB'); e = r.color_ramp.elements; r.color_ramp.interpolation = interp
        while len(e) < len(stops): e.new(.5)
        for i, (p, c) in enumerate(stops): e[i].position = p; e[i].color = hexc(c) if isinstance(c, str) else (c, c, c, 1)
        self.t.links.new(fac, r.inputs[0]); return r.outputs[0]
    def mix(self, f, a, b, mode='MIX'):
        x = self.t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = mode; x.clamp_factor = True
        for s, v in ((x.inputs[0], f), (x.inputs[6], a), (x.inputs[7], b)):
            if hasattr(v, 'is_output'): self.t.links.new(v, s)
            else: s.default_value = hexc(v) if isinstance(v, str) else v
        return x.outputs[2]
    def math(self, op, a, b=0.):
        x = self.t.nodes.new('ShaderNodeMath'); x.operation = op
        for s, v in ((x.inputs[0], a), (x.inputs[1], b)):
            if hasattr(v, 'is_output'): self.t.links.new(v, s)
            else: s.default_value = v
        return x.outputs[0]
    def out(self, shader): o = self.t.nodes.new('ShaderNodeOutputMaterial'); self.t.links.new(shader, o.inputs[0]); return self.m

def mat(name, cols, rough=.75, scale=3., bump=.25, bscale=14., rnd=.35, metal=0., spec=.4, moss=None, wear=None, stretch=(1, 1, 1), sheen=0., emit=None, wet=0.):
    """Material pintado: manchas grandes de color, variación por pieza, grano en relieve y (opcional) musgo arriba o desgaste."""
    b = N(name)
    co = b.n('TexCoord').outputs['Object']
    mp = b.n('Mapping', Vector=co); mp.inputs['Scale'].default_value = stretch
    v = mp.outputs[0]
    n1 = b.n('TexNoise', Vector=v, Scale=scale, Detail=5., Roughness=.62).outputs[0]
    n2 = b.n('TexNoise', Vector=v, Scale=bscale, Detail=6., Roughness=.65).outputs[0]
    isl = b.n('NewGeometry').outputs['Random Per Island']
    f = b.math('ADD', b.math('MULTIPLY', b.math('SUBTRACT', n1, .5), 1.7), .5)
    f = b.math('ADD', f, b.math('MULTIPLY', b.math('SUBTRACT', isl, .5), rnd*2))
    c = b.ramp(f, [(i/(len(cols)-1)*.8+.1 if len(cols) > 1 else 0, h) for i, h in enumerate(cols)])
    c = b.mix(.55, c, b.ramp(n2, [(.25, .25), (.5, .62), (.75, 1.)]), 'OVERLAY')
    if wear:
        w = b.ramp(b.n('TexNoise', Vector=v, Scale=scale*2.3, Detail=8., Roughness=.75).outputs[0], [(.52, 0.), (.6, 1.)])
        c = b.mix(b.math('MULTIPLY', w, .85), c, wear)
    if moss:
        nz = b.n('SeparateXYZ', Vector=b.n('NewGeometry').outputs['Normal']).outputs[2]
        mm = b.math('MULTIPLY', b.ramp(nz, [(.35, 0.), (.8, 1.)]), b.ramp(n1, [(.42, 0.), (.56, 1.)]))
        c = b.mix(mm, c, moss)
    bp = b.n('Bump', Strength=bump, Distance=.08, Height=n2).outputs[0]
    p = b.n('BsdfPrincipled', Base_Color=c, Normal=bp, Metallic=metal)
    p.inputs['Specular IOR Level'].default_value = spec
    rr = b.math('ADD', b.math('MULTIPLY', b.math('SUBTRACT', n2, .5), .5), rough-wet)
    b.t.links.new(rr, p.inputs['Roughness'])
    if sheen: p.inputs['Sheen Weight'].default_value = sheen; p.inputs['Sheen Roughness'].default_value = .4
    if emit: p.inputs['Emission Color'].default_value = hexc(emit[0]); p.inputs['Emission Strength'].default_value = emit[1]
    return b.out(p.outputs[0])
def glow(name, col, k=3.):
    b = N(name); e = b.n('Emission', Strength=k); e.inputs[0].default_value = hexc(col); return b.out(e.outputs[0])

# ------------------------------------------------------------------ geometría
class Mesh:
    """Acumula piezas en una sola malla (rápido con miles de ladrillos)."""
    def __init__(self): self.v = []; self.f = []; self.n = 0
    def add(self, v, f): self.v.append(np.asarray(v, float)); self.f += [tuple(i+self.n for i in q) for q in f]; self.n += len(v)
    def box(self, c, s, r=(0, 0, 0), b=.03, jit=0.):
        """Caja con biselado de verdad (24 vértices) centrada en c."""
        hx, hy, hz = s[0]/2, s[1]/2, s[2]/2; b = min(b, hx*.9, hy*.9, hz*.9); vs = []; idx = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    j = [random.uniform(-jit, jit) for _ in range(3)]
                    for a in range(3):
                        p = [sx*(hx-b), sy*(hy-b), sz*(hz-b)]; p[a] = (sx*hx, sy*hy, sz*hz)[a]
                        idx[(sx, sy, sz, a)] = len(vs); vs.append([p[i]+j[i] for i in range(3)])
        fs = []
        for a in range(3):
            o = [i for i in range(3) if i != a]
            for s1 in (-1, 1):
                q = []
                for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    k = [0, 0, 0]; k[a] = s1; k[o[0]] = u; k[o[1]] = w; q.append(idx[(*k, a)])
                fs.append(q)
            for u in (-1, 1):
                for w in (-1, 1):
                    k1 = [0, 0, 0]; k2 = [0, 0, 0]; k1[a] = -1; k2[a] = 1
                    for k in (k1, k2): k[o[0]] = u; k[o[1]] = w
                    fs.append([idx[(*k1, o[0])], idx[(*k2, o[0])], idx[(*k2, o[1])], idx[(*k1, o[1])]])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1): fs.append([idx[(sx, sy, sz, a)] for a in range(3)])
        R = np.array(Euler(r).to_matrix()); self.add(np.array(vs)@R.T+np.array(c), fs)
    def tube(self, pts, r, seg=10, cap=True):
        """Tubo por una lista de puntos; r número o lista."""
        P = np.asarray(pts, float); n = len(P); rs = r if hasattr(r, '__len__') else [r]*n; vs = []; up = np.array([.13, .97, .21])
        for i in range(n):
            t = P[min(i+1, n-1)]-P[max(i-1, 0)]; t = t/(np.linalg.norm(t)+1e-9)
            a = np.cross(t, up); 
            if np.linalg.norm(a) < .05: a = np.cross(t, [1, 0, 0])
            a /= np.linalg.norm(a); b = np.cross(t, a)
            for k in range(seg): q = 2*math.pi*k/seg; vs.append(P[i]+(a*math.cos(q)+b*math.sin(q))*rs[i])
        fs = [(i*seg+k, i*seg+(k+1)%seg, (i+1)*seg+(k+1)%seg, (i+1)*seg+k) for i in range(n-1) for k in range(seg)]
        if cap: fs += [tuple(range(seg))[::-1], tuple((n-1)*seg+k for k in range(seg))]
        self.add(vs, fs)
    def lathe(self, prof, c=(0, 0, 0), seg=28):
        """Torno: perfil [(radio, z)...] alrededor del eje Z."""
        vs = []; n = len(prof)
        for r, z in prof:
            for k in range(seg): q = 2*math.pi*k/seg; vs.append((c[0]+r*math.cos(q), c[1]+r*math.sin(q), c[2]+z))
        fs = [(i*seg+k, i*seg+(k+1)%seg, (i+1)*seg+(k+1)%seg, (i+1)*seg+k) for i in range(n-1) for k in range(seg)]
        self.add(vs, fs+[tuple(range(seg))[::-1], tuple((n-1)*seg+k for k in range(seg))])
    def ball(self, c, r, seg=20, rings=12):
        r = r if hasattr(r, '__len__') else (r, r, r); vs = []; fs = []
        for i in range(rings+1):
            a = math.pi*i/rings
            for k in range(seg): q = 2*math.pi*k/seg; vs.append((c[0]+r[0]*math.sin(a)*math.cos(q), c[1]+r[1]*math.sin(a)*math.sin(q), c[2]+r[2]*math.cos(a)))
        for i in range(rings):
            for k in range(seg): fs.append((i*seg+k, (i+1)*seg+k, (i+1)*seg+(k+1)%seg, i*seg+(k+1)%seg))
        self.add(vs, fs)
    def poly(self, pts, y0, y1):
        """Extruye un polígono (x,z) entre y0 e y1."""
        n = len(pts); vs = [(p[0], y0, p[1]) for p in pts]+[(p[0], y1, p[1]) for p in pts]
        a = sum(pts[i][0]*pts[(i+1) % n][1]-pts[(i+1) % n][0]*pts[i][1] for i in range(n))
        o = list(range(n)) if a > 0 else list(range(n))[::-1]
        fs = [tuple(o), tuple(i+n for i in o[::-1])]+[(o[(i+1) % n], o[i], o[i]+n, o[(i+1) % n]+n) for i in range(n)]
        self.add(vs, fs)
    def obj(self, m, smooth=False, at=(0, 0, 0), bevel=0, sub=0, disp=0):
        me = bpy.data.meshes.new('m'); me.from_pydata(np.concatenate(self.v).tolist() if self.v else [], [], self.f); me.materials.append(m)
        if smooth: me.shade_smooth()
        o = bpy.data.objects.new('o', me); o.location = at; bpy.context.scene.collection.objects.link(o)
        if bevel: x = o.modifiers.new('b', 'BEVEL'); x.width = bevel; x.segments = 2
        if sub: x = o.modifiers.new('s', 'SUBSURF'); x.levels = sub; x.render_levels = sub
        if disp:
            t = bpy.data.textures.new('t', 'CLOUDS'); t.noise_scale = disp[1]; x = o.modifiers.new('d', 'DISPLACE'); x.texture = t; x.strength = disp[0]; x.texture_coords = 'GLOBAL'
        return o
def copy(o, dx=0, dy=0, dz=0):
    c = o.copy(); c.location = (o.location[0]+dx, o.location[1]+dy, o.location[2]+dz); bpy.context.scene.collection.objects.link(c); return c
def clearobjs():
    for o in list(bpy.data.objects):
        if o.type in ('MESH', 'CURVE', 'META'): bpy.data.objects.remove(o)

# ------------------------------------------------------------------ render
def shot(x0, x1, z0, z1, ppt=PPT, tilt=TILT, y=0., samples=None):
    """Encuadra x0..x1, z0..z1 en el plano y y devuelve la imagen RGBA (uint8, BGRA de cv2)."""
    s = bpy.context.scene; cam = s.camera; w, h = x1-x0, z1-z0
    if samples: s.cycles.samples = samples
    s.render.resolution_x = round(w*ppt); s.render.resolution_y = round(h*ppt); s.render.resolution_percentage = 100
    cam.data.ortho_scale = max(w, h); cam.rotation_euler = (math.pi/2-tilt, 0, 0)
    # el punto (cx, y, cz) queda en el centro; con inclinación, la altura se mide en el plano de la imagen
    cx, cz = (x0+x1)/2, (z0+z1)/2; D = 60
    cam.location = (cx, y-D*math.cos(tilt), cz+D*math.sin(tilt))
    p = f'{TMP}/{os.getpid()}.png'; s.render.filepath = p; bpy.ops.render.render(write_still=True)
    return cv2.imread(p, cv2.IMREAD_UNCHANGED)
def save(img, path): os.makedirs(os.path.dirname(path) or '.', exist_ok=True); cv2.imwrite(path, img, [cv2.IMWRITE_PNG_COMPRESSION, 6])
def seam(img, ov, axis=1):
    """Hace periódica una textura fundiendo 'ov' píxeles sobrantes con el principio."""
    a = img.astype(np.float32); a = a if axis == 1 else a.transpose(1, 0, 2); n = a.shape[1]-ov
    r = a[:, :n].copy(); k = np.linspace(0, 1, ov)[None, :, None]; k = k*k*(3-2*k)
    r[:, :ov] = a[:, :ov]*k+a[:, n:]*(1-k)
    return (r if axis == 1 else r.transpose(1, 0, 2)).round().astype(np.uint8)
