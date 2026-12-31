"""Dibuja con Blender (Cycles) las hojas de jugadores a partir del cuerpo continuo de cuerpo.py (3.25).
  python3 blender_hojas.py celdas <dir> [k n]   dibuja las poses fi % n == k y guarda una .npz por pose en <dir>
  python3 blender_hojas.py junta <dir> <sprites>  monta jug0..9.png y dorsal.lua
Variables: SOLO=0,22 (solo esas poses), DIRS=0,3 (solo esas direcciones), MUESTRAS, VER=1 (guarda una vista en color)."""
import sys, os, math, time
import numpy as np
from PIL import Image, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
ARGS = sys.argv[1:]; sys.argv = [sys.argv[0]]
import sprites as SP, cuerpo as C
CELL, SS = SP.CELL, 2
PX = CELL*SS
BASE = ['skin', 'hands', 'shirt', 'shorts', 'socks', 'boots', 'hair']
# cada marca va en un canal de un pase propio (AOV): al salir suavizada por el muestreo, es directamente la cobertura
CH = dict(skin=(1, 0), hands=(1, 1), shirt=(1, 2), shorts=(2, 0), socks=(2, 1), boots=(2, 2), hair=(3, 0), stripes=(3, 1), band=(3, 2),
          sash=(4, 0), solid=(4, 1), beard=(4, 2), hband=(5, 0), extra=(5, 1))
GAIN = float(os.environ.get('GAIN', .62))
# de una vez se dibuja una tira de 5 celdas: el jugador solo y, al lado, cuatro copias con cada peinado añadido
# EXTRAS=quiff,fade SINBASE=1 dibuja solo esas copias y las añade a las .npz que ya existen
LIST = [x for x in os.environ.get('EXTRAS', '').split(',') if x] or list(C.EXTRA)
SINBASE = bool(os.environ.get('SINBASE'))
CELLS = ([] if SINBASE else [None]) + LIST
NS = len(CELLS)
STEP = CELL/SP.PXM

def setup():
    import bpy, mathutils
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.samples = int(os.environ.get('MUESTRAS', 12)); sc.cycles.use_denoising = False
    sc.cycles.use_adaptive_sampling = False
    sc.cycles.max_bounces = 2; sc.cycles.diffuse_bounces = 1; sc.cycles.glossy_bounces = 1; sc.cycles.transparent_max_bounces = 2
    sc.render.resolution_x = PX*NS; sc.render.resolution_y = PX; sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.media_type = 'MULTI_LAYER_IMAGE'      # Blender 5: primero el tipo de medio
    sc.render.image_settings.file_format = 'OPEN_EXR_MULTILAYER'; sc.render.image_settings.color_depth = '16'
    sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('HILOS', 2))
    vl = sc.view_layers[0]
    vl.use_pass_diffuse_direct = vl.use_pass_diffuse_indirect = vl.use_pass_glossy_direct = True
    for i in range(1, 6):
        a = vl.aovs.add(); a.name = 'a%d' % i; a.type = 'COLOR'
    cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = NS*CELL/SP.PXM
    ob = bpy.data.objects.new('c', cam); sc.collection.objects.link(ob); sc.camera = ob
    ob.location = SP.GROUND_OFF*SP.SUP - SP.DIR*20 + np.array([(NS - 1)/2*STEP, 0, 0])
    ob.rotation_euler = mathutils.Vector(SP.DIR).to_track_quat('-Z', 'Y').to_euler()
    sun = bpy.data.lights.new('s', 'SUN'); sun.energy = 2.6; sun.angle = math.radians(10)
    so = bpy.data.objects.new('s', sun); sc.collection.objects.link(so)
    so.rotation_euler = mathutils.Vector(-SP.LIGHT).to_track_quat('-Z', 'Y').to_euler()
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = .75
    bpy.ops.mesh.primitive_plane_add(size=90)
    bpy.context.object.is_shadow_catcher = True
    m = bpy.data.materials.new('cuerpo'); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (1, 1, 1, 1); b.inputs['Roughness'].default_value = .5
    for i in range(1, 6):
        at = nt.nodes.new('ShaderNodeAttribute'); at.attribute_name = 'a%d' % i
        ao = nt.nodes.new('ShaderNodeOutputAOV'); ao.aov_name = 'a%d' % i
        nt.links.new(at.outputs['Color'], ao.inputs['Color'])
    roots = []
    for i in range(NS):
        r = bpy.data.objects.new('raiz%d' % i, None); sc.collection.objects.link(r); r.location = (i*STEP, 0, 0); roots.append(r)
    return bpy, sc, m, roots

def add_mesh(bpy, sc, mat, roots, name, v, f, tg):
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.tolist(), [], f.tolist()); me.update()
    me.polygons.foreach_set('use_smooth', [True]*len(me.polygons))
    n = len(v)
    cols = {i: np.zeros((n, 4), dtype=np.float32) for i in range(1, 6)}
    def mark(key, val):
        a, c = CH[key]; cols[a][:, c] = val
    mark('extra' if name in C.EXTRA else name, 1.0)
    for k, val in tg.items(): mark(k, val)
    for i in range(1, 6):
        ca = me.color_attributes.new('a%d' % i, 'FLOAT_COLOR', 'POINT')
        cols[i][:, 3] = 1; ca.data.foreach_set('color', cols[i].ravel())
    me.materials.append(mat)
    obs = []
    where = [i for i, c in enumerate(CELLS) if c == name] if name in C.EXTRA else range(NS)
    for i in where:
        o = bpy.data.objects.new('%s%d' % (name, i), me); sc.collection.objects.link(o); o.parent = roots[i]; obs.append(o)
    return obs

def read_exr(path):
    import OpenEXR
    f = OpenEXR.File(path); ch = {}
    for pt in f.parts: ch.update(pt.channels)          # Blender 5 escribe cada pase en una parte del fichero
    def get(suffix):
        for k, c in ch.items():
            if k.endswith('.' + suffix): return np.asarray(c.pixels, dtype=np.float32)
        raise KeyError(suffix + ' no está en ' + ', '.join(ch))
    return get

def lum(a): return a[..., :3].mean(axis=-1)
def down(a): return a.reshape(CELL, SS, CELL, SS).mean(axis=(1, 3))
def lay(sh, cov):
    c = down(cov); s = down(sh*cov)
    s = np.where(c > 1e-4, s/np.maximum(c, 1e-6), 0)
    return np.stack([SP.fill(s, c), c], axis=-1)

def cell_layers(bpy, sc, tmp):
    out = {}
    sc.render.filepath = tmp; bpy.ops.render.render(write_still=True)
    g = read_exr(tmp)
    cut = lambda a, i: a[:, i*PX:(i + 1)*PX]
    A = {i: g('a%d' % i) for i in range(1, 6)}
    covs = {k: np.clip(A[a][..., c], 0, 1) for k, (a, c) in CH.items()}
    comb = g('Combined')
    diff = np.clip(lum(g('Diffuse Direct')) + lum(g('Diffuse Indirect')), 0, None)*GAIN
    gloss = np.clip(lum(g('Glossy Direct')), 0, None)
    allc = np.clip(sum(covs[k] for k in BASE) + covs['extra'], 0, 1)
    shade_all = np.clip(np.where(allc > .02, diff/np.maximum(allc, .02), 0), 0, 1)      # los pases vienen premultiplicados por la cobertura
    if not SINBASE:
        cov = {k: cut(v, 0) for k, v in covs.items()}; shade = cut(shade_all, 0)
        alpha = np.clip(cut(comb, 0)[..., 3], 0, 1)
        body = np.clip(sum(cov[k] for k in BASE), 0, 1)
        for k in BASE: out[k] = lay(shade, cov[k])
        for k in ('stripes', 'band', 'sash', 'solid'): out['shirt2_' + k] = lay(shade, cov[k]*cov['shirt'])
        out['beard'] = lay(shade, cov['beard']*cov['skin']); out['band'] = lay(shade, cov['hband'])
        tot = down(body)
        out['spec'] = np.stack([np.ones_like(tot), np.clip(down(cut(gloss, 0))*.5, 0, 1)], axis=-1)
        sil = Image.fromarray((tot*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.6))
        out['outline'] = np.stack([np.zeros_like(tot), np.asarray(sil)/255.0], axis=-1)
        shd = np.clip((alpha - body)/SHK, 0, 1)*(body < .5)
        shd = Image.fromarray((down(shd)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.8))
        out['shadow'] = np.stack([np.zeros_like(tot), np.asarray(shd)/255.0], axis=-1)
    for i, ex in enumerate(CELLS):
        if ex: out[ex] = lay(cut(shade_all, i), cut(covs['extra'], i))
    if os.environ.get('VER') and not SINBASE: print('luz sin ganancia p50/p90/p99', np.round(np.percentile((diff/GAIN/np.maximum(allc, .02))[allc > .9], [50, 90, 99]), 3), 'sombra max', float((alpha - body).max()))
    return out, (comb if os.environ.get('VER') else None)

SHK = float(os.environ.get('SHK', .8))
def celdas(outdir, k=0, n=1):
    os.makedirs(outdir, exist_ok=True)
    bpy, sc, mat, roots = setup()
    solo = set(int(x) for x in os.environ.get('SOLO', '').split(',') if x)
    dirs = [int(x) for x in os.environ.get('DIRS', '').split(',') if x] or list(range(SP.NDIR))
    tmp = '/tmp/bl/h%d.exr' % os.getpid()
    cache = {}
    for fi, (kind, ph) in enumerate(SP.FRAMES):
        if fi % n != k or (solo and fi not in solo): continue
        dst = os.path.join(outdir, 'pose%03d.npz' % fi)
        if os.path.exists(dst) and not solo and not SINBASE: continue
        if SINBASE and (not os.path.exists(dst) or (LIST[0] in np.load(dst) and not os.environ.get('FORZAR'))): continue
        t = time.time()
        base = kind.rstrip('+')
        J = SP.frameJoints(base, ph)
        obs = [o for name, (v, f, tg) in C.meshes(J).items() for o in add_mesh(bpy, sc, mat, roots, name, v, f, tg)]
        tm = time.time() - t
        res = {}; meta = np.zeros((SP.NDIR, 7), dtype=np.float32)
        for di in range(SP.NDIR):
            ang = -(di + (.5 if kind.endswith('+') else 0))*2*math.pi/SP.NDIR
            Jr = SP.heading(J, ang)
            meta[di] = SP.dorsal(SP.build(Jr)[1])
            if di not in dirs: continue
            for r in roots: r.rotation_euler = (0, 0, ang)
            L, view = cell_layers(bpy, sc, tmp)
            for name, a in L.items():
                res.setdefault(name, np.zeros((SP.NDIR, CELL, CELL, 2), dtype=np.uint8))[di] = (np.clip(a, 0, 1)*255 + .5).astype(np.uint8)
            if view is not None:
                Image.fromarray((np.clip(view, 0, 1)**(1/2.2)*255).astype(np.uint8), 'RGBA').save('/tmp/bl/ver_%03d_%d.png' % (fi, di))
        if SINBASE:
            z = np.load(dst); old = {k: z[k] for k in z.files}; old.update(res); res = old; meta = res.pop('meta')
        np.savez_compressed(dst, meta=meta, **res)
        mes = set(o.data for o in obs)
        for o in obs: bpy.data.objects.remove(o)
        for me in mes: bpy.data.meshes.remove(me)
        print('pose %d %s  malla %.1fs  total %.1fs' % (fi, kind, tm, time.time() - t), flush=True)

def junta(celdir, OUT):
    nF = len(SP.FRAMES); WR = SP.WRAP
    names = [x for pr in list(SP.PACK) + list(SP.PACK2) for x in pr]
    sheets = {nm: np.zeros((CELL*SP.NDIR*((nF + WR - 1)//WR), CELL*WR, 2), dtype=np.uint8) for nm in names}
    metas = []
    for fi in range(nF):
        fn = os.path.join(celdir, 'pose%03d.npz' % fi)
        if not os.path.exists(fn): print('falta la pose', fi); metas.append(np.zeros((SP.NDIR, 7))); continue
        z = np.load(fn); metas.append(z['meta'])
        for nm in names:
            if nm not in z: continue
            for di in range(SP.NDIR):
                r, c = di + SP.NDIR*(fi//WR), fi % WR
                sheets[nm][r*CELL:(r + 1)*CELL, c*CELL:(c + 1)*CELL] = z[nm][di]
    sheets['shadow'][..., 1] = np.clip(sheets['shadow'][..., 1]*1.45, 0, 255).astype(np.uint8)      # la sombra de Blender sale más suave: se refuerza
    for i, (a, b) in enumerate(list(SP.PACK) + list(SP.PACK2)):
        Image.fromarray(np.concatenate([sheets[a], sheets[b]], axis=2), 'RGBA').save(os.path.join(OUT, 'jug%d.png' % i), optimize=True)
    with open(os.path.join(OUT, 'dorsal.lua'), 'w') as fh:
        fh.write('-- generado por blender_hojas.py: por dirección y pose, {x, y, exx, exy, eyx, eyy, visible}\nreturn {\n')
        for di in range(SP.NDIR):
            fh.write(' {' + ', '.join('{%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.2f}' % tuple(metas[fi][di]) for fi in range(nF)) + '},\n')
        fh.write('}\n')

if __name__ == '__main__':
    if ARGS[0] == 'celdas': celdas(ARGS[1], *(int(x) for x in ARGS[2:4]))
    elif ARGS[0] == 'junta': junta(ARGS[1], ARGS[2])
