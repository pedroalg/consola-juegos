"""Prueba: dibuja con Blender (Cycles) el futbolista de cuerpo.py en varias poses desde la cámara del partido.
Uso: python3 blender_prueba.py salida.png"""
import sys, os, math, time
import numpy as np
import bpy
sys.argv = [sys.argv[0]] + sys.argv[1:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sprites as SP, cuerpo as C

COL = dict(skin=(.80, .55, .40), hands=(.80, .55, .40), shirt=(.72, .06, .08), shorts=(.82, .82, .82), socks=(.72, .06, .08), boots=(.03, .03, .035), hair=(.07, .045, .03))
def setup(px):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 48; sc.cycles.use_denoising = False
    sc.render.resolution_x = sc.render.resolution_y = px
    sc.render.film_transparent = True
    sc.view_settings.view_transform = 'Standard'
    cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = SP.CELL/SP.PXM
    ob = bpy.data.objects.new('c', cam); sc.collection.objects.link(ob); sc.camera = ob
    import mathutils
    loc = SP.GROUND_OFF*SP.SUP - SP.DIR*20
    ob.location = loc
    ob.rotation_euler = mathutils.Vector(SP.DIR).to_track_quat('-Z', 'Y').to_euler()
    sun = bpy.data.lights.new('s', 'SUN'); sun.energy = 2.6; sun.angle = math.radians(12)
    so = bpy.data.objects.new('s', sun); sc.collection.objects.link(so)
    so.rotation_euler = mathutils.Vector(-SP.LIGHT).to_track_quat('-Z', 'Y').to_euler()
    w = bpy.data.worlds.new('w'); sc.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.75, .82, 1, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = .6
    # suelo que solo recoge la sombra
    bpy.ops.mesh.primitive_plane_add(size=20)
    g = bpy.context.object; g.is_shadow_catcher = True
    mats = {}
    for k, c in COL.items():
        m = bpy.data.materials.new(k); m.use_nodes = True
        b = m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = (*c, 1)
        b.inputs['Roughness'].default_value = .35 if k == 'boots' else (.6 if k in ('skin', 'hands') else .8)
        mats[k] = m
    return mats

def figure(J, mats, res):
    obs = []
    for name, (v, f) in C.meshes(J, res).items():
        me = bpy.data.meshes.new(name)
        me.from_pydata(v.tolist(), [], f.tolist()); me.update()
        me.polygons.foreach_set('use_smooth', [True]*len(me.polygons))
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        o.data.materials.append(mats[name]); obs.append(o)
    return obs

def main():
    out = sys.argv[1]; px = int(os.environ.get('PX', 384)); res = float(os.environ.get('RES', .011))
    poses = [(k, float(p)) for k, p in (x.split(':') for x in os.environ.get('POSES', 'idle:0,run:1.18,run:3.53,strike:0,ready:0,dive:0,slide:0,celebrate:0').split(','))]
    dirs = [int(x) for x in os.environ.get('DIRS', '0,1,3,5').split(',')]
    C.HEAD = float(os.environ.get('HEAD', 1))
    mats = setup(px)
    from PIL import Image
    sheet = Image.new('RGBA', (px*len(poses), px*len(dirs)), (51, 128, 64, 255))
    for r, di in enumerate(dirs):
        for c, (kind, ph) in enumerate(poses):
            t = time.time()
            J = SP.heading(SP.frameJoints(kind, ph), -di*2*math.pi/SP.NDIR)
            obs = figure(J, mats, res)
            t1 = time.time()
            bpy.context.scene.render.filepath = '/tmp/bl/cell%d.png' % os.getpid()
            bpy.ops.render.render(write_still=True)
            im = Image.open('/tmp/bl/cell%d.png' % os.getpid()).convert('RGBA')
            sheet.alpha_composite(im, (c*px, r*px))
            for o in obs:
                me = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
            print(kind, di, 'malla %.1fs dibujo %.1fs' % (t1 - t, time.time() - t1), flush=True)
    sheet.convert('RGB').save(out, quality=92)
main()
