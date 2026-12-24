from kit3d import *
import sys
def bricks(W, H, m, mm, bw=.5, bh=.21, gap=.03, depth=.12, jit=.012, miss=0.):
    M = Mesh(); rows = round(H/bh); bh = H/rows; n = round(W/bw); bw = W/n
    for r in range(rows):
        for i in range(n):
            if random.random() < miss: continue
            x = (i+(.5 if r % 2 else 0)+.5)*bw
            M.box((x, random.uniform(-.018, .018)-depth/2, (r+.5)*bh), (bw-gap, depth, bh-gap), (random.uniform(-.02, .02), random.uniform(-.012, .012), random.uniform(-.03, .03)), .018, jit)
    o = M.obj(m)
    for dx in (-W, W): copy(o, dx)
    for dz in (-H, H):
        for dx in (-W, 0, W): copy(o, dx, 0, dz)
    P = Mesh(); P.box((W/2, .06, H/2), (W*4, .1, H*4)); P.obj(mm); return o
if __name__ == '__main__':
    random.seed(1); s = reset(); rig()
    br = mat('brick', ['#6a3226', '#a85238', '#c9764e', '#8c4a34'], .85, 2.2, .5, 18, .5)
    mo = mat('mortar', ['#6a5c50', '#94846f'], .95, 3, .6, 30)
    t = time.time(); bricks(6, 6, br, mo); im = shot(0, 6, 0, 6, tilt=0); print('t', time.time()-t); save(im, '/tmp/shots/brick.png')
