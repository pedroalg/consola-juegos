"""Enemigos y objetos animados. python3 fauna.py salida/ [bicho...]"""
import kit3d
from bichos import *
tp = 2*pi
def spin(nm, n, f, fps=24, loop=True): return dict(n=n, f=f, fps=fps, loop=loop)

# ------------------------------------------------------------------ PERRO (cuatro patas). tipo: calle, guardia, chacal
DS = dict(calle=dict(a='#a8703c', b='#7a4a26', c='#ecd2a4', d='#4a2c1a', slim=1., ear='flop', col='#c0282c'),
          guardia=dict(a='#3c3a48', b='#26242e', c='#b8703a', d='#16141c', slim=1.06, ear='up', col='#5a5f6a'),
          mastin=dict(a='#7a5648', b='#4a3038', c='#e0b088', d='#2c1c24', slim=1.3, ear='flop', col='#a81c24'),
          chacal=dict(a='#d29c54', b='#a8743a', c='#f4e0b4', d='#5a3a20', slim=.8, ear='tall', col='#2f8a8a'))
def perro(kind):
    def mk():
        q = DS[kind]; r = Rig(); s = q['slim']; ink = plain('tinta', '#0e0a10', .2, .8); eye = plain('ojo', '#f0c040' if kind != 'calle' else '#e8a030', .15, .8, coat=1); wh = plain('diente', '#fff6e0', .3, .6); red = plain('lengua', '#c8485a', .4, .5); col = plain('collar', q['col'], .5, .4); hi = glow('brillo', '#ffffff', 1.6)
        def bc(p): # lomo oscuro, panza clara
            x, y, z = p; n = sin(x*9+y*5)*.04
            if z < -.15+n: return q['c']
            if z > .13+n: return q['d'] if kind == 'guardia' else q['b']
            if kind == 'calle' and (x+.1)**2+(z-.05)**2 < .06: return q['c']
            return q['a']
        cm = (-.9, 0, -.35); B = Mesh(); B.ball((.24*1, 0, .02), (.33, .27*s, .31*s), 22, 14); B.ball((-.05, 0, .03), (.36, .235*s, .255*s), 22, 14); r.add('chest', furry(B, bc, 2600, .085, .012, cm, .4, 1))
        H = Mesh(); H.ball((0, 0, 0), (.27, .225*s, .235*s), 20, 14); r.add('rump', furry(H, bc, 1500, .085, .012, cm, .4, 2))
        N_ = Mesh(); N_.lathe([(.16*s, -.05), (.19*s, .1), (.165*s, .3), (.13, .36)], seg=18); r.add('neck', furry(N_, lambda p: q['a'], 900, .1, .012, (0, 0, -1), .45, 3))
        C = Mesh(); C.tube([(.185*s*cos(a), .185*s*sin(a), .16+.02*cos(a)) for a in np.linspace(0, tp, 28)], .035, 8); X = Mesh()
        if kind in ('guardia', 'mastin'):
            for a in range(12): v = np.array([cos(a*tp/12), sin(a*tp/12), 0]); X.tube([v*.2+[0, 0, .16], v*.31+[0, 0, .16]], [.028, .002], 8)
        else: X.lathe([(.001, .0), (.045, .01), (.045, .03), (.001, .04)], (.22*s, 0, .08), 14)
        r.add('collar', C.obj(col, True), X.obj(plain('metal', '#d8c070' if kind not in ('guardia', 'mastin') else '#b8c0cc', .25, .9), True))
        E = Mesh(); E.ball((0, 0, 0), (.245, .235*s, .225), 22, 14); E.ball((.06, 0, .06), (.18, .2*s, .16), 18, 12)
        def hc(p):
            if p[2] < -.08 and p[0] > 0: return q['c']
            if abs(abs(p[1])-.10) < .035 and .11 < p[2] < .19 and p[0] > .1: return q['c']
            return q['a'] if kind != 'guardia' or p[2] < 0 else q['b']
        L = .34 if kind == 'chacal' else .28; S = Mesh(); S.lathe([(.05, 0), (.15*s, .02), (.125*s, L*.5), (.10*s, L*.9), (.05, L)], seg=18); v = S.v[0]; S.v[0] = np.stack([v[:, 2]+.14, v[:, 1], -v[:, 0]*.78-.03], 1)
        no = Mesh(); no.ball((.15+L, 0, .025), (.05, .062, .045), 14, 10); ey = Mesh(); pu = Mesh(); h2 = Mesh(); br = Mesh(); sh = Mesh()
        for k in (-1, 1):
            c = (.19, k*.105*s, .085); ey.ball(c, (.05, .05, .052), 14, 10); pu.ball((c[0]+.036, c[1]+k*.004, c[2]), (.026, .027, .03), 12, 8); h2.ball((c[0]+.056, c[1]-.012, c[2]+.02), .009, 8, 6); br.ball((c[0]+.01, c[1], c[2]+.055), (.06, .06, .028), 12, 8); sh.tube([(c[0]+.05, c[1]-.04, c[2]-.03), (c[0]+.05, c[1]+.04, c[2]+.03)], .01, 6); sh.tube([(c[0]+.05, c[1]-.04, c[2]+.03), (c[0]+.05, c[1]+.04, c[2]-.03)], .01, 6)
        tt = Mesh()
        for k in (-1, 1): tt.tube([(.14+L*.86, k*.055, -.07), (.14+L*.86, k*.055, -.14)], [.016, .002], 6); tt.tube([(.14+L*.6, k*.075, -.08), (.14+L*.6, k*.075, -.125)], [.012, .002], 6)
        r.add('head', furry(E, hc, 1700, .07, .011, (-.9, 0, -.1), .4, 4), furry(S, lambda p: q['c'] if p[2] < .06 else q['a'], 900, .035, .009, (-.8, 0, -.1), .4, 5), no.obj(ink, True), furry(br, lambda p: q['d'], 160, .03, .008, (0, 0, .2), .5, 6)); r.add('eye', ey.obj(eye, True), pu.obj(ink, True), h2.obj(hi, True)); r.add('x', sh.obj(ink, True)); r.add('teeth', tt.obj(wh, True))
        J = Mesh(); J.ball((L*.45, 0, 0), (L*.62, .085*s, .045), 16, 10); g = Mesh(); g.ball((L*.55, 0, .035), (L*.5, .055, .018), 14, 8); t2 = Mesh()
        for k in (-1, 1): t2.tube([(L*.92, k*.045, .03), (L*.92, k*.045, .09)], [.014, .002], 6)
        r.add('jaw', furry(J, lambda p: q['c'], 400, .035, .009, (-.8, 0, 0), .4, 7), g.obj(red, True), t2.obj(wh, True))
        for k, nme in ((-1, 'R'), (1, 'L')):
            e = Mesh(); n = 8; ln = {'flop': .24, 'up': .26, 'tall': .4}[q['ear']]; vs = []
            for j in range(n):
                t = j/(n-1); w = (.095*(1-t**2.2)+.012) if q['ear'] == 'flop' else .1*(1-t)**.8+.006
                for i in range(12): a = tp*i/12; vs.append((w*cos(a), .035*(1-t*.6)*sin(a), t*ln))
            e.add(vs, [(j*12+i, j*12+(i+1) % 12, (j+1)*12+(i+1) % 12, (j+1)*12+i) for j in range(n-1) for i in range(12)]); r.add('ear'+nme, furry(e, lambda p: q['d'], 420, .05, .01, (0, 0, .8), .35, 8))
            for f, a1, a2 in (('F', .105, .075), ('B', .15, .075)):
                l1, l2 = (.27, .27) if f == 'F' else (.28, .29); r.add('u'+f+nme, furry(capsule(l1, a1*s, a2*s), lambda p: q['a'], 520, .055, .011, (0, 0, .6), .4, 9)); r.add('d'+f+nme, furry(capsule(l2-.05, a2*s*.95, .052), lambda p, l2=l2: q['c'] if p[2] > l2*.55 else q['a'], 480, .045, .01, (0, 0, .6), .4, 10))
                pw = Mesh(); pw.ball((.03, 0, 0), (.1, .072, .055), 14, 10)
                for i in (-1, 0, 1): pw.ball((.11, i*.04, -.01), (.035, .03, .035), 8, 6)
                r.add('p'+f+nme, furry(pw, lambda p: q['c'], 260, .03, .009, (.2, 0, 0), .4, 11))
        for i in range(7): b = Mesh(); rr = .055*(1-i*.07)*(1.25 if kind == 'chacal' else 1); b.ball((0, 0, 0), (rr, rr, .07), 12, 8); r.add(f't{i}', furry(b, lambda p, i=i: q['d'] if i > 4 and kind != 'calle' else (q['c'] if i > 4 else q['a']), 260, .07, .011, (0, 0, 1), .45, 20+i))
        r.kind = q; return r
    return mk
def D0(**k):
    p = dict(z=.62, x=0, pitch=0, body=0, neck=.75, head=.1, hy=-14, yaw=-20, jaw=0, ear=0, FL=(.30, 0, 0), FR=(.38, 0, 0), BL=(-.42, 0, 0), BR=(-.34, 0, 0), tail=(-1.0, .25), tw=0, tws=.2, eye=1, hip=0, roll=0); p.update(k); return p
def pose_perro(r, p):
    q = r.kind; piv = T3(0, 0, 0); r.root = RZ(radians(p['yaw']))@T3(p['x'], 0, 0); L = p['pitch']; c = (0, p['z']); C = lambda dx, dz: (c[0]+dx*cos(L)+dz*sin(L), c[1]-dx*sin(L)+dz*cos(L))
    ch = C(.06, 0); r.set('chest', T3(ch[0], 0, ch[1])@RY(L)@RX(p['roll'])); ru = C(-.36, .0); ru = (ru[0], ru[1]+p['hip']); r.set('rump', T3(ru[0], 0, ru[1])@RY(L+p['body']))
    nb = C(.33, .12); na = pi/2-p['neck']+L*.6; r.set('neck', T3(nb[0], 0, nb[1])@RY(na)); r.set('collar', T3(nb[0], 0, nb[1])@RY(na))
    hd = (nb[0]+sin(na)*.38, nb[1]+cos(na)*.38); HM = T3(hd[0]+.04, 0, hd[1]+.03)@RZ(radians(p['hy']))@RY(p['head'])
    for k in ('head', 'eye', 'x', 'teeth'): r.set(k, HM)
    r.set('jaw', HM@T3(.13, 0, -.1)@RY(.12+p['jaw'])); r.show('eye', p['eye'] == 1); r.show('x', p['eye'] == 0); r.show('teeth', p['jaw'] > .15)
    for k, n in ((-1, 'R'), (1, 'L')):
        if q['ear'] == 'flop': M = HM@T3(-.05, k*.19, .15)@RX(-k*(2.1-p['ear']*.9))@RY(-.2-p['ear']*.4)
        else: M = HM@T3(-.07, k*.12, .16)@RX(-k*.28)@RY(-.12-p['ear']*.9)
        r.set('ear'+n, M@RZ(pi/2 if q['ear'] != 'flop' else 0))
        for f, l1, l2, bx, by, bend in (('F', .27, .27, .2, .15, 1), ('B', .28, .29, -.38, .13, -1)):
            h = C(bx, -.06); h = (h[0], h[1]+(p['hip'] if f == 'B' else 0)); t = p[f+n]; a = (t[0], t[1]+.055); kn, a = ik(h, a, l1, l2, bend); y = k*by*q['slim']; bone(r, 'u'+f+n, h, kn, y*.9, y); bone(r, 'd'+f+n, kn, a, y, y); r.set('p'+f+n, T3(a[0], y, a[1])@RY(t[2]))
    a, cv = p['tail']; z = [ru[0]-.2*cos(L), 0, ru[1]+.12]
    for i in range(7): w = sin(p['tw']-i*.5)*p['tws']; dx, dz = sin(a), cos(a); r.set(f't{i}', T3(*z)@RY(a)); z[0] += dx*.085; z[2] += dz*.085; z[1] += w*.12*i/6; a += cv
def an_perro():
    A = {}
    def legs(t, amp, lift, ph): 
        d = {}
        for k, x0 in (('FL', .28), ('FR', .28), ('BL', -.40), ('BR', -.40)): a = t*tp+ph[k]; s = max(0, sin(a)); d[k] = (x0+amp*cos(a), lift*s, .8*s if cos(a) < 0 else -.3*s)
        return d
    W = dict(FL=0, FR=pi, BL=pi*1.5, BR=pi*.5); G = dict(FL=0, FR=.7, BL=pi*.95, BR=pi*.95+.6)
    A['idle'] = spin('i', 16, lambda t: D0(z=.61+.006*sin(t*tp), head=.08+.02*sin(t*tp), jaw=.25+.08*sin(t*tp*3), tw=t*tp*2, tws=.5), 14)
    A['walk'] = spin('w', 16, lambda t: D0(z=.60+.012*cos(2*t*tp), head=.1+.04*sin(2*t*tp), neck=.62, tw=t*tp*2, tws=.4, **legs(t, .2, .13, W)), 24)
    A['sniff'] = spin('s', 16, lambda t: D0(z=.57+.01*cos(2*t*tp), pitch=.16, neck=-.42+.05*sin(3*t*tp), head=.95+.08*sin(3*t*tp), hy=-8, tw=t*tp*2, tws=.3, tail=(-1.5, .12), **legs(t, .16, .1, W)), 20)
    A['alert'] = spin('a', 8, lambda t: D0(z=.64, neck=1.0+.02*sin(t*tp), head=-.02, ear=-.35, tail=(-.35, .02), hy=-18), 14)
    def run(t): a = t*tp; return D0(z=.62+.07*sin(a+.6), pitch=.13*sin(a+2.2), neck=.32, head=.12-.08*sin(a), jaw=.42+.14*sin(a), ear=.8, tail=(-1.45, .02), tw=a*2, **legs(t, .42, .26, G))
    A['run'] = spin('r', 12, run, 28)
    A['bark'] = spin('b', 8, lambda t: D0(z=.60, x=.03*max(0, sin(2*t*tp)), neck=.85, head=-.18*max(0, sin(2*t*tp)), jaw=.15+.65*max(0, sin(2*t*tp)), ear=.3, tail=(-.4, .02), pitch=-.05, FL=(.34, 0, 0), FR=(.44, 0, 0)), 18)
    A['warn'] = spin('c', 6, lambda t: D0(z=.46, x=-.10+.012*sin(t*tp*2), pitch=.18, hip=.10, neck=.18, head=.12, jaw=.34, ear=.9, tail=(-1.1, .05), tw=t*tp*3, tws=.5, FL=(.40, 0, 0), FR=(.50, 0, 0), BL=(-.40, 0, 0), BR=(-.30, 0, 0)), 18)
    A['lunge'] = spin('l', 5, lambda t: D0(z=.70, x=.08, pitch=lerp(-.38, .22, t), neck=.42, head=.02, jaw=.78-.3*t, ear=1, tail=(-1.6, 0), FL=(.62, .5-.2*t, -.5), FR=(.7, .42-.2*t, -.5), BL=(-.72+.2*t, .12+.12*t, .9), BR=(-.66+.2*t, .06+.12*t, .9)), 16, False)
    A['stun'] = spin('st', 12, lambda t: D0(z=.50, x=-.02, pitch=-.55, hip=-.02, neck=.8, head=.25+.12*sin(t*tp), hy=-16+14*cos(t*tp), jaw=.3, eye=0, ear=.2, tail=(-1.9, .1), FL=(.26, 0, 0), FR=(.32, 0, 0), BL=(-.18, 0, 0), BR=(-.08, 0, 0)), 16)
    A['hurt'] = spin('h', 1, lambda t: D0(z=.62, pitch=-.3, neck=1.0, head=-.4, jaw=.7, eye=0, ear=1, FL=(.5, .25, 0), FR=(.56, .3, 0)), 10)
    return A

# ------------------------------------------------------------------ RATA
def rata():
    r = Rig(); ink = plain('tinta', '#120a12', .15, .9); pink = plain('rosa', '#e08a94', .5, .4); red = plain('ojo', '#e83a30', .15, .9, coat=1)
    B = Mesh(); B.ball((0, 0, 0), (.34, .22, .22), 22, 14); r.add('body', furry(B, lambda p: '#b8b0b4' if p[2] < -.08 else ('#5a5868' if p[2] > .1 else '#7c788a'), 2200, .085, .011, (-.9, 0, -.3), .35, 1))
    H = Mesh(); H.lathe([(.01, -.12), (.12, -.08), (.145, 0), (.12, .12), (.06, .24), (.025, .29)], seg=18); v = H.v[0]; H.v[0] = np.stack([v[:, 2], v[:, 1], -v[:, 0]*.9], 1); n = Mesh(); n.ball((.295, 0, 0), .034, 10, 8); e = Mesh(); w = Mesh(); t = Mesh()
    for k in (-1, 1):
        e.ball((.11, k*.095, .065), .034, 12, 8)
        for i in range(3): w.tube([(.24, k*.03, -.01), (.22, k*.18, -.05+i*.05)], [.005, .001], 4)
    for k in (-1, 1): t.box((.24, k*.018, -.075), (.02, .03, .07), b=.005)
    r.add('head', furry(H, lambda p: '#b8b0b4' if p[2] < -.05 else '#7c788a', 1000, .045, .009, (-.9, 0, 0), .35, 2), n.obj(pink, True), e.obj(red, True), w.obj(plain('b', '#ffffff', .4), True), t.obj(plain('d', '#ffedc0', .3), True))
    for k, nm in ((-1, 'R'), (1, 'L')):
        E = Mesh(); E.ball((0, 0, .09), (.03, .1, .11), 16, 12); I = Mesh(); I.ball((.02, 0, .09), (.02, .075, .085), 14, 10); r.add('ear'+nm, E.obj(plain('or', '#8a7e8c', .7), True), I.obj(pink, True))
        for f in 'FB': r.add('l'+f+nm, capsule(.12, .04, .025).obj(plain('pata', '#8a7e8c', .7), True)); p = Mesh(); p.ball((.03, 0, 0), (.06, .03, .02), 10, 6); r.add('p'+f+nm, p.obj(pink, True))
    for i in range(12): b = Mesh(); b.tube([(0, 0, -.035), (0, 0, .035)], .028*(1-i/14), 8); r.add(f't{i}', b.obj(pink, True))
    return r
def Z0(**k): p = dict(z=.25, pitch=0, head=.1, hz=0, legs=[(.18, 0), (.2, 0), (-.2, 0), (-.16, 0)], tw=0, ta=-1.5, x=0, up=0, ear=0); p.update(k); return p
def pose_rata(r, p):
    r.root = RZ(radians(-20))@T3(p['x'], 0, 0); L = p['pitch']; r.set('body', T3(0, 0, p['z'])@RY(L)); h = (.3*cos(L), p['z']-.3*sin(L)+.05+p['hz']); HM = T3(h[0], 0, h[1])@RZ(-.2)@RY(p['head']); r.set('head', HM)
    for k, nm, i in ((-1, 'R', 0), (1, 'L', 1)):
        r.set('ear'+nm, HM@T3(-.06, k*.1, .08)@RX(-k*.45)@RY(-.2-p['ear']))
        for f, j, bx in (('F', 0, .16), ('B', 2, -.2)):
            t = p['legs'][j+i]; a = (bx*cos(L), p['z']-bx*sin(L)-.1); b = (t[0], t[1]+.025); bone(r, 'l'+f+nm, a, b, k*.13); r.set('p'+f+nm, T3(b[0], k*.13, b[1]))
    a = p['ta']; q = [-.3*cos(L), 0, p['z']+.3*sin(L)]
    for i in range(12): c = a+sin(p['tw']-i*.55)*.35; r.set(f't{i}', T3(*q)@RY(c)); q[0] += sin(c)*.065; q[2] += cos(c)*.065
def an_rata():
    def run(t):
        a = t*tp; f = lambda x, o: (x+.12*cos(a+o), .07*max(0, sin(a+o))); return Z0(z=.24+.03*sin(a), pitch=.1*sin(a+1), head=.05, legs=[f(.18, 0), f(.2, .6), f(-.18, pi), f(-.16, pi+.6)], tw=a, ear=.5)
    return dict(run=spin('', 10, run, 28), idle=spin('', 12, lambda t: Z0(z=.30, pitch=-.75, head=.1+.12*sin(t*tp*3), hz=.02, legs=[(.22, .22), (.24, .2), (-.16, 0), (-.12, 0)], tw=t*tp), 14),
      hop=spin('', 3, lambda t: Z0(z=.32, pitch=-.35+.6*t, head=-.1, legs=[(.32, .2), (.34, .18), (-.34, .08), (-.32, .06)], ta=-1.7, tw=1, ear=.6), 12, False), warn=spin('', 4, lambda t: Z0(z=.19, pitch=.12, x=.01*sin(t*tp*2), head=.0, ta=-.9, tw=t*tp, ear=.7), 16))

# ------------------------------------------------------------------ CANGREJO y ESCARABAJO
def cangrejo():
    r = Rig(); sh = plain('caparazon', '#d8502c', .35, .7, .4, coat=.5, scale=18); lt = plain('panza', '#f8b478', .5, .5); ink = plain('tinta', '#120a12', .15, .9); wh = plain('b', '#ffffff', .2, .8)
    B = Mesh(); B.ball((0, 0, 0), (.42, .28, .2), 28, 16)
    for i in range(9): a = -.3+i*.45; B.ball((.36*cos(a), -.02, .16*sin(a)+.02), .04, 8, 6)
    b2 = Mesh(); b2.ball((0, -.03, -.05), (.36, .28, .15), 22, 12); r.add('body', B.obj(sh, True), b2.obj(lt, True))
    for k, nm in ((-1, 'R'), (1, 'L')):
        s = Mesh(); s.tube([(k*.12, -.18, .12), (k*.14, -.2, .32)], .022, 8); e = Mesh(); e.ball((k*.14, -.2, .36), .06, 14, 10); q = Mesh(); q.ball((k*.13, -.25, .36), .032, 10, 8); r.add('eye'+nm, s.obj(sh, True), e.obj(wh, True), q.obj(ink, True))
        r.add('a1'+nm, capsule(.2, .05, .045).obj(sh, True)); c = Mesh(); c.ball((0, 0, .1), (.12, .08, .14), 16, 12); r.add('c0'+nm, c.obj(sh, True)); up = Mesh(); up.tube([(-.05, 0, .16), (-.09, 0, .28), (-.02, 0, .38)], [.06, .05, .008], 10); dn = Mesh(); dn.tube([(.06, 0, .16), (.09, 0, .26), (.02, 0, .35)], [.045, .035, .008], 10); r.add('c1'+nm, up.obj(sh, True)); r.add('c2'+nm, dn.obj(sh, True))
        for i in range(3): r.add(f'l{i}'+nm, capsule(.16, .032, .026).obj(sh, True)); r.add(f'm{i}'+nm, capsule(.2, .026, .006).obj(sh, True))
    return r
def pose_cang(r, p):
    r.root = T3(0, 0, 0); r.set('body', T3(0, 0, p['z']))
    for k, nm in ((-1, 'R'), (1, 'L')):
        r.set('eye'+nm, T3(0, 0, p['z'])@RY(k*.06*sin(p['a']))); g = p['g']; a = (k*.34, p['z']+.04); e = (k*(.5-.08*g), p['z']+.1+.2*g); bone(r, 'a1'+nm, a, e, -.16, -.24); M = T3(e[0], -.26, e[1])@RY(k*(.5-.55*g)+k*.08*sin(p['a']*2)); r.set('c0'+nm, M@Matrix.Diagonal((k, 1, 1, 1))); o = p['o']; r.set('c1'+nm, M@Matrix.Diagonal((k, 1, 1, 1))@RY(-o)); r.set('c2'+nm, M@Matrix.Diagonal((k, 1, 1, 1))@RY(o))
        for i in range(3): q = p['a']*1+i*2.1+(0 if k > 0 else pi); h = (k*(.2+.08*i), p['z']-.08); f = (k*(.36+.17*i)+.08*cos(q)*p['w'], .0+.08*max(0, sin(q))*p['w']); m = ((h[0]+f[0])/2+k*.05, max(h[1], f[1])+.13); y = -.12+.12*i; bone(r, f'l{i}'+nm, h, m, y); bone(r, f'm{i}'+nm, m, f, y)
def an_cang(): return dict(run=spin('', 10, lambda t: dict(z=.27+.02*sin(2*t*tp), a=t*tp, g=.25, o=.05, w=1), 26), idle=spin('', 12, lambda t: dict(z=.25+.012*sin(t*tp), a=t*tp, g=.1, o=.08+.12*max(0, sin(2*t*tp)), w=0), 14), warn=spin('', 6, lambda t: dict(z=.3, a=t*tp, g=1.1, o=.1+.32*abs(sin(t*tp)), w=0), 20))
def escarabajo():
    r = Rig(); sh = plain('elitro', '#1c7a72', .18, .9, coat=1); dk = plain('oscuro', '#10343c', .3, .8, coat=.6); gd = plain('oro', '#e8b03c', .25, .9); ink = plain('tinta', '#0c0a10', .3)
    B = Mesh(); B.ball((-.04, 0, 0), (.34, .26, .23), 26, 16); g = Mesh(); g.tube([(-.04+.35*cos(a), 0, .235*sin(a)) for a in np.linspace(.25, pi, 20)], .012, 6); bl = Mesh(); bl.ball((0, 0, -.06), (.3, .24, .13), 18, 10); r.add('body', B.obj(sh, True), g.obj(gd, True), bl.obj(dk, True)); H = Mesh(); H.ball((.32, 0, -.03), (.15, .18, .14), 18, 12)
    for a in (-.5, 0, .5): H.tube([(.42, a*.2, .02), (.52, a*.3, .08)], [.035, .006], 8)
    e = Mesh(); e.ball((.38, -.12, .04), .035); e.ball((.38, .12, .04), .035); r.add('head', H.obj(dk, True), e.obj(gd, True))
    for k, nm in ((-1, 'R'), (1, 'L')):
        for i in range(3): r.add(f'l{i}'+nm, capsule(.13, .028, .022).obj(ink, True)); r.add(f'm{i}'+nm, capsule(.15, .02, .008).obj(ink, True))
    return r
def pose_esc(r, p):
    r.root = RZ(radians(-22))@T3(0, 0, p['z'])@RY(p['roll'])@T3(0, 0, -p['z']); z = p['z']; r.set('body', T3(0, 0, z)); r.set('head', T3(-.1*p['tuck'], 0, z-.08*p['tuck'])@RY(p['tuck']*.9))
    for k, nm in ((-1, 'R'), (1, 'L')):
        for i in range(3):
            q = p['a']+i*2.1+(0 if k > 0 else pi); x = .2-.2*i; r.show(f'l{i}'+nm, p['tuck'] < .5); r.show(f'm{i}'+nm, p['tuck'] < .5); h = (x, z-.08); f = (x+(.08-.1*i)+.08*cos(q), .06*max(0, sin(q))); m = (x+.02, z-.04); bone(r, f'l{i}'+nm, h, m, k*.18, k*.3); bone(r, f'm{i}'+nm, m, f, k*.3, k*.34)
def an_esc(): return dict(run=spin('', 10, lambda t: dict(z=.25+.01*sin(t*tp*2), a=t*tp, tuck=0, roll=0), 26), idle=spin('', 8, lambda t: dict(z=.24+.008*sin(t*tp), a=0, tuck=0, roll=0), 12), warn=spin('', 4, lambda t: dict(z=.22, a=0, tuck=.45, roll=.06*sin(t*tp)), 16), roll=spin('', 12, lambda t: dict(z=.24, a=0, tuck=1, roll=t*tp), 28))

# ------------------------------------------------------------------ AVES y MURCIÉLAGO
def ave(kind):
    def mk():
        c = dict(cuervo=('#3e3c50', '#5c5c7c', '#2c2a3a', '#3c3c44', '#e8d040'), gaviota=('#f2f0ec', '#9aa4b4', '#4a4e5a', '#f0a030', '#201820'), murcielago=('#54404e', '#7a5462', '#38283a', '#6a4a58', '#f0d040'))[kind]; r = Rig(); r.bat = kind == 'murcielago'; ink = plain('tinta', '#0c0a10', .2); eye = plain('ojo', c[4], .15, .9, coat=1)
        B = Mesh(); B.ball((0, 0, 0), (.24, .15, .145), 20, 12) if not r.bat else B.ball((0, 0, 0), (.17, .15, .19), 20, 12); r.add('body', furry(B, lambda p: c[1] if p[2] > .06 and kind == 'gaviota' else c[0], 1100, .09, .014, (-1, 0, -.1), .3, 1))
        H = Mesh(); H.ball((0, 0, 0), (.125, .115, .115), 18, 12); e = Mesh(); pu = Mesh()
        for k in (-1, 1): e.ball((.075, k*.075, .035), .034, 12, 8); pu.ball((.098, k*.086, .037), .017, 8, 6)
        o = [furry(H, lambda p: c[0], 600, .05, .011, (-1, 0, 0), .35, 2), e.obj(eye, True), pu.obj(ink, True)]
        if r.bat:
            E = Mesh()
            for k in (-1, 1): E.add([(.02, k*.03, .08), (-.04, k*.13, .05), (-.02, k*.11, .3)], [(0, 1, 2)])
            t = Mesh()
            for k in (-1, 1): t.tube([(.11, k*.03, -.05), (.115, k*.03, -.1)], [.01, .001], 6)
            o += [E.obj(plain('oreja', c[1], .7), False), t.obj(plain('d', '#ffffff', .3), True)]
        else: K = Mesh(); K.tube([(.09, 0, 0), (.18, 0, -.005), (.26, 0, -.04)], [.05, .035, .006], 10); o.append(K.obj(plain('pico', c[3], .35, .6), True))
        r.add('head', *o); wm = plain('ala', c[1], .7, .3, .3, scale=22); wd = plain('alad', c[2], .7, .3, .3, scale=22)
        for k, nm in ((-1, 'R'), (1, 'L')):
            for part, L in (('w1', .30), ('w2', .42)):
                M = Mesh(); D = Mesh()
                if r.bat:
                    M.add([(.1, 0, 0), (.12, k*L, .02), (-.12, k*L, 0), (-.2, k*L*.5, -.02), (-.14, 0, 0)] if part == 'w1' else [(.12, 0, .02), (.02, k*L, 0), (-.16, k*L*.72, -.02), (-.1, k*L*.42, 0), (-.24, k*L*.3, -.02), (-.12, 0, 0)], [tuple(range(5 if part == 'w1' else 6))]); D.tube([(.1, 0, 0), (.12, k*L, .02)] if part == 'w1' else [(.12, 0, .02), (.02, k*L, 0)], .014, 6)
                    if part == 'w2': D.tube([(.12, 0, .02), (-.16, k*L*.72, -.02)], .008, 5); D.tube([(.12, 0, .02), (-.24, k*L*.3, -.02)], .008, 5)
                else:
                    n = 6 if part == 'w1' else 8; M.ball((.03, k*L/2, 0), (.09, L/2+.03, .035), 14, 8)
                    for i in range(n): y = L*(i+.5)/n; ln = .28 if part == 'w1' else .30-.012*i; sw = 0 if part == 'w1' else (i/n)**1.5*.9; dx, dy = -cos(sw)*ln, sin(sw)*ln*k; w = .04; D.add([(.0, k*(y-w), .004*i), (.0, k*(y+w), .004*i), (dx, k*y+dy+k*w*.7, -.01), (dx-.03, k*y+dy, -.01), (dx, k*y+dy-k*w*.7, -.01)], [(0, 1, 2, 3, 4)])
                r.add(part+nm, M.obj(wm, True), D.obj(wd))
        T = Mesh()
        if not r.bat:
            for i in range(5): a = (i-2)*.17; T.add([(-.15, -.03, 0), (-.15, .03, 0), (-.42*cos(a)+0, .42*sin(a)+.035, .0), (-.45*cos(a), .45*sin(a), .0), (-.42*cos(a), .42*sin(a)-.035, .0)], [(0, 1, 2, 3, 4)])
        else: T.ball((-.12, 0, -.12), .03)
        r.add('tail', T.obj(wd)); F = Mesh()
        for k in (-1, 1): F.tube([(0, k*.06, -.12), (-.02, k*.06, -.24), (.05, k*.06, -.26)], .012, 6)
        r.add('feet', F.obj(plain('pata', c[3], .5), True)); return r
    return mk
def pose_ave(r, p):
    r.root = RZ(radians(p.get('yaw', -32)))@T3(0, 0, .5+p['z'])@RY(p['pitch'])@RX(.28); r.set('body', Matrix()); r.set('head', T3(.21, 0, .06)@RY(-p['pitch']*.6) if not r.bat else T3(.1, 0, .2)); r.set('tail', RY(p.get('t', .05))); r.set('feet', Matrix() if not p.get('perch') else T3(0, 0, 0)); r.show('feet', p.get('perch', 0) == 1)
    for k, nm in ((-1, 'R'), (1, 'L')):
        a, b, f = p['w1'], p['w2'], p.get('fold', 0); M = T3(.04, k*.1, .05)@RZ(k*f*1.25)@RX(k*a); r.set('w1'+nm, M); r.set('w2'+nm, M@T3(0, k*.3, 0)@RZ(k*f*1.0)@RX(k*(b)))
def an_ave():
    return dict(fly=spin('', 12, lambda t: dict(z=-.05*sin(t*tp), pitch=.02, w1=.75*sin(t*tp)+.12, w2=.6*sin(t*tp-1.1)), 28), glide=spin('', 6, lambda t: dict(z=0, pitch=.08, w1=.18+.05*sin(t*tp), w2=-.12), 12), dive=spin('', 3, lambda t: dict(z=0, pitch=.75, w1=.55+.05*sin(t*tp), w2=.1, fold=.45), 14), perch=spin('', 14, lambda t: dict(z=-.22+.006*sin(t*tp), pitch=-.35, w1=-.85, w2=-.15, fold=1.0, perch=1, yaw=-32+14*(1 if .3 < t < .6 else 0)), 10), warn=spin('', 6, lambda t: dict(z=.02*sin(t*tp*2), pitch=-.5, w1=1.05+.12*sin(t*tp*2), w2=.25), 18))

# ------------------------------------------------------------------ LA VECINA (busto en la ventana)
def vecina():
    r = Rig(); skin = plain('piel', '#e8b48e', .55, .35); robe = plain('bata', '#8a4fae', .8, .2, .4, scale=26); hair = plain('pelo', '#c8c4d4', .6, .4, .5, scale=30); rul = plain('rulo', '#f07aa4', .4, .5); ink = plain('tinta', '#1a1018', .3); lip = plain('labio', '#b83048', .35, .6); wh = plain('b', '#ffffff', .2, .7); nar = plain('nariz', '#e09a7e', .5, .4)
    B = Mesh(); B.ball((0, 0, .1), (.36, .24, .42), 24, 14); c = Mesh()
    for i in range(12): a = tp*i/12; c.ball((.17*cos(a), .14*sin(a)-.02, .46), .06, 10, 8)
    r.add('body', B.obj(robe, True), c.obj(plain('cuello', '#f4e4f4', .8), True)); H = Mesh(); H.ball((0, 0, 0), (.215, .21, .245), 24, 16); n = Mesh(); n.ball((0, -.22, -.02), (.05, .06, .055)); hr = Mesh(); hr.ball((0, .05, .06), (.25, .23, .26), 22, 14); ru = Mesh()
    for i in range(3):
        for j in range(4): a = -1.05+j*.7; ru.tube([(.22*sin(a)-.07, -.1+i*.14, .20+.09*cos(a)), (.22*sin(a)+.07, -.1+i*.14, .20+.09*cos(a))], .055, 12)
    e = Mesh(); p = Mesh(); g = Mesh(); br = Mesh()
    for k in (-1, 1): e.ball((k*.085, -.185, .03), (.045, .03, .04), 14, 10); p.ball((k*.082, -.212, .025), (.018, .012, .02), 10, 8); g.tube([(k*.085+.068*cos(a), -.225, .03+.06*sin(a)) for a in np.linspace(0, tp, 20)], .009, 6); br.tube([(k*.03, -.215, .085), (k*.14, -.19, .13)], .014, 6)
    g.tube([(-.02, -.235, .03), (.02, -.235, .03)], .008, 6); r.add('head', H.obj(skin, True), n.obj(nar, True), hr.obj(hair, True), ru.obj(rul, True), e.obj(wh, True), p.obj(ink, True), g.obj(ink, True), br.obj(hair, True)); m = Mesh(); m.ball((0, -.195, -.11), (.055, .03, .03), 14, 8); r.add('mouth', m.obj(lip, True))
    for nm in 'RL': r.add('a'+nm, capsule(.28, .085, .075).obj(robe, True)); r.add('b'+nm, capsule(.24, .075, .05).obj(robe, True)); h = Mesh(); h.ball((0, 0, .04), (.055, .05, .065), 14, 10); r.add('h'+nm, h.obj(skin, True))
    P = Mesh(); P.lathe([(.12, -.24), (.18, .04), (.21, .04), (.21, .12), (.17, .12)]); L = Mesh(); random.seed(2)
    for i in range(70): L.ball((R(-.17, .17), R(-.17, .1), R(.12, .36)), (R(.03, .06), .025, R(.03, .06)), 6, 5)
    F = Mesh()
    for i in range(6): F.ball((R(-.16, .16), R(-.2, 0), R(.26, .42)), .045, 8, 6)
    r.add('pot', P.obj(plain('maceta', '#b8643a', .7, .3, .3), True), L.obj(plain('hoja', '#4a8a40', .6), True), F.obj(plain('flor', '#e84048', .5), True)); return r
def pose_vec(r, p):
    r.root = T3(0, 0, 0)@RX(-.0); r.set('body', T3(0, -.1, .15+p['z'])@RX(p['f']*.4)); hz = .95+p['z']; hy = -.18-p['f']*.25; M = T3(p.get('x', 0), hy, hz-.06*p['f'])@RX(p['f']*.45)@RZ(p.get('t', 0)); r.set('head', M); r.set('mouth', M@Matrix.Diagonal((1, 1, 1+p['m']*1.6, 1)))
    for k, nm in ((-1, 'R'), (1, 'L')): a = (k*.29, .48+p['z']); h = (k*p['hx'], p['hz']+p['z']); e, h = ik(a, h, .28, .26, k); bone(r, 'a'+nm, a, e, -.12, -.24); bone(r, 'b'+nm, e, h, -.24, -.34); dx, dz = h[0]-e[0], h[1]-e[1]; r.set('h'+nm, T3(h[0], -.35, h[1])@RY(atan2(dx, dz)))
    r.show('pot', p['pot'] > 0); r.set('pot', T3(0, -.36, p['hz']+p['z']+.02))
def an_vec():
    return dict(look=spin('', 12, lambda t: dict(z=.02*sin(t*tp), f=.35, m=.2, t=.5*sin(t*tp), hx=.36, hz=.12, pot=0), 14), aim=spin('', 10, lambda t: dict(z=0, f=.1+.05*sin(t*tp), m=.3, t=.12*sin(t*tp), hx=.21, hz=lerp(.95, 1.05, .5+.5*sin(t*tp)), pot=1), 14), throw=spin('', 6, lambda t: dict(z=0, f=.6+.3*sin(t*pi), m=1, hx=.24, hz=lerp(.8, .2, t), pot=0), 18, False), angry=spin('', 8, lambda t: dict(z=0, f=.3, m=.5+.5*sin(t*tp*2), t=.1*sin(t*tp*2), hx=.44, hz=.86+.1*sin(t*tp*2), pot=0), 18))
# ------------------------------------------------------------------ PESCADO
def pez():
    r = Rig(); b = N('escama'); co = b.n('TexCoord').outputs['Object']; v = b.n('TexVoronoi', Vector=co, Scale=16.).outputs[0]; z = b.n('SeparateXYZ', Vector=co).outputs[2]; c = b.ramp(b.math('ADD', b.math('MULTIPLY', z, 2.2), .5), [(.15, '#f0f8ff'), (.45, '#7cc4ec'), (.8, '#1f66b0')]); c = b.mix(b.math('MULTIPLY', v, .5), c, '#123a70'); p = b.n('BsdfPrincipled', Base_Color=c, Roughness=.22, Metallic=.35, Normal=b.n('Bump', Strength=.35, Height=v).outputs[0]); p.inputs['Coat Weight'].default_value = .8; m = b.out(p.outputs[0]); fin = plain('aleta', '#3a90d8', .3, .7, coat=.5)
    B = Mesh(); B.lathe([(.005, -.44), (.07, -.38), (.155, -.22), (.18, -.05), (.15, .12), (.07, .3), (.04, .36)], seg=24); q = B.v[0]; B.v[0] = np.stack([-q[:, 2], q[:, 1]*.62, q[:, 0]], 1); F = Mesh(); F.poly([(-.33, 0), (-.62, .22), (-.54, 0), (-.62, -.22)], -.018, .018); F.poly([(.08, .15), (-.12, .3), (-.18, .12)], -.012, .012); F.poly([(.02, -.14), (-.08, -.25), (-.12, -.12)], -.012, .012); e = Mesh(); pu = Mesh()
    for k in (-1, 1): e.ball((.27, k*.078, .035), (.045, .025, .045), 14, 10); pu.ball((.275, k*.098, .035), (.022, .014, .026), 10, 8)
    r.add('p', B.obj(m, True), F.obj(fin), e.obj(plain('b', '#ffffff', .15, .8), True), pu.obj(plain('tinta', '#0a0a14', .1, .9), True)); return r
def pose_pez(r, p): r.root = T3(0, 0, .5)@RZ(p['a'])@RY(-.2); r.set('p', Matrix())
an_pez = lambda: dict(spin=spin('', 16, lambda t: dict(a=t*tp), 16))
def corazon():
    r = Rig(); M = Mesh(); pts = [(.38*(sin(t)**3), .38*(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))/16) for t in np.linspace(0, tp, 40)[:-1]]; M.poly(pts, -.09, .09); r.add('h', M.obj(plain('rojo', '#e02c40', .15, .8, coat=1), False, bevel=.07)); return r
LIST = dict(
  perro=(perro('calle'), pose_perro, an_perro, (-1.35, 1.35, -.15, 1.65), 5), guardia=(perro('guardia'), pose_perro, an_perro, (-1.35, 1.35, -.15, 1.65), 5), chacal=(perro('chacal'), pose_perro, an_perro, (-1.35, 1.35, -.15, 1.75), 5),
  mastin=(perro('mastin'), pose_perro, an_perro, (-1.35, 1.35, -.15, 1.65), 5),
  rata=(rata, pose_rata, an_rata, (-1.15, .85, -.1, 1.0), 5), cangrejo=(cangrejo, pose_cang, an_cang, (-1, 1, -.1, 1.15), 5), escarabajo=(escarabajo, pose_esc, an_esc, (-.75, .75, -.1, .75), 5),
  cuervo=(ave('cuervo'), pose_ave, an_ave, (-1, 1, -.4, 1.4), 5), gaviota=(ave('gaviota'), pose_ave, an_ave, (-1, 1, -.4, 1.4), 5), murcielago=(ave('murcielago'), pose_ave, an_ave, (-1, 1, -.4, 1.4), 5),
  vecina=(vecina, pose_vec, an_vec, (-.8, .8, -.1, 1.65), 5), pez=(pez, pose_pez, an_pez, (-.75, .75, 0, 1), 0), pezoro=(pez, pose_pez, an_pez, (-.75, .75, 0, 1), 0), corazon=(corazon, lambda r, p: (setattr(r, 'root', T3(0, 0, .5)@RZ(p['a'])), r.set('h', Matrix())), lambda: dict(spin=spin('', 1, lambda t: dict(a=.35))), (-.55, .55, 0, 1.05), 0))
if __name__ == '__main__':
    out = sys.argv[1]
    for nm in (sys.argv[2:] or LIST):
        kit3d.CMAP.clear(); kit3d.CMAP.update({'#f0f8ff': '#fff4c0', '#7cc4ec': '#ffc83c', '#1f66b0': '#d07a10', '#123a70': '#8a4a08', '#3a90d8': '#ffb020'} if nm == 'pezoro' else {}); setup(int(os.environ.get('SPP', '20'))); f, p, a, box, tl = LIST[nm]; random.seed(4); An = a()
        if os.environ.get('TEST'): An = {k: {**d, 'n': 1, 'f': (lambda t, d=d: d['f'](.3))} for k, d in An.items()}
        render_all(nm, f, p, An, box, out, tilt=radians(tl), ppt=170 if nm == 'mastin' else PPT)
