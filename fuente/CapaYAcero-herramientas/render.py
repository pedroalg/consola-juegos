"""Dibuja fotogramas del juego sin LÖVE: traduce love.graphics a cairo. Sirve para revisar el arte y generar cover.png.
   python3 render.py . ../CapaYAcero salida/"""
import sys, math, os
import cairocffi as cairo
try:
    import lupa.luajit21 as lupa
except ImportError:
    import lupa.luajit20 as lupa

here, game, out = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(out, exist_ok=True)

class Gfx:
    def __init__(self): self.resize(1280, 720); self.images = []
    def resize(self, w, h, scale=1):
        self.w, self.h, self.px = w, h, scale
        self.surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, int(w*scale), int(h*scale))
        self.c = cairo.Context(self.surf); self.c.scale(scale, scale); self.main = self.c
        self.base = self.c.get_matrix(); self.cur_base = self.base
        self.stack = []; self.col = (1, 1, 1, 1); self.font = None
        self.c.set_line_join(cairo.LINE_JOIN_BEVEL)
    def begin(self):
        self.c.set_matrix(self.base); self.c.set_operator(cairo.OPERATOR_OVER)
        self.c.set_source_rgba(0, 0, 0, 1); self.c.paint(); self.stack = []
    def save(self, path): self.surf.write_to_png(path)
    def getDimensions(self): return self.w, self.h
    def setColor(self, r, g=None, b=None, a=None):
        if g is None: t = list(r.values()); r, g, b = t[0], t[1], t[2]; a = t[3] if len(t) > 3 else 1
        self.col = (r, g, b, 1 if a is None else a); self.c.set_source_rgba(*self.col)
    def _paint(self, mode):
        self.c.set_source_rgba(*self.col)
        if mode == 'fill': self.c.fill()
        else: self.c.stroke()
    def rectangle(self, mode, x, y, w, h, rx=None, ry=None):
        c = self.c
        if rx and w > 2*rx and h > 2*rx:
            c.new_sub_path(); c.arc(x+w-rx, y+rx, rx, -math.pi/2, 0); c.arc(x+w-rx, y+h-rx, rx, 0, math.pi/2)
            c.arc(x+rx, y+h-rx, rx, math.pi/2, math.pi); c.arc(x+rx, y+rx, rx, math.pi, 1.5*math.pi); c.close_path()
        else: c.rectangle(x, y, w, h)
        self._paint(mode)
    def circle(self, mode, x, y, r, seg=None):
        self.c.new_sub_path(); self.c.arc(x, y, max(r, 0), 0, 2*math.pi); self._paint(mode)
    def ellipse(self, mode, x, y, rx, ry, seg=None):
        c = self.c; m = c.get_matrix(); c.translate(x, y); c.scale(max(rx, 1e-3), max(ry, 1e-3)); c.new_sub_path(); c.arc(0, 0, 1, 0, 2*math.pi); c.set_matrix(m); self._paint(mode)
    def _path(self, pts):
        if len(pts) == 1 and not isinstance(pts[0], (int, float)): pts = list(pts[0].values())
        self.c.move_to(pts[0], pts[1])
        for i in range(2, len(pts), 2): self.c.line_to(pts[i], pts[i+1])
    def polygon(self, mode, *pts): self._path(pts); self.c.close_path(); self._paint(mode)
    def line(self, *pts): self._path(pts); self._paint('line')
    def arc(self, mode, typ, x, y, r, a1, a2, seg=None):
        c = self.c; c.new_sub_path()
        if typ == 'pie': c.move_to(x, y)
        c.arc(x, y, r, a1, a2)
        if typ != 'open': c.close_path()
        self._paint(mode)
    def push(self): self.stack.append(self.c.get_matrix())
    def pop(self): self.c.set_matrix(self.stack.pop())
    def translate(self, x, y): self.c.translate(x, y)
    def scale(self, x, y=None): self.c.scale(x, x if y is None else y)
    def rotate(self, a): self.c.rotate(a)
    def setLineWidth(self, w): self.c.set_line_width(w)
    def setLineJoin(self, j): self.c.set_line_join({'bevel': cairo.LINE_JOIN_BEVEL, 'miter': cairo.LINE_JOIN_MITER}.get(j, cairo.LINE_JOIN_BEVEL))
    def setBlendMode(self, m, alpha=None): self.c.set_operator(cairo.OPERATOR_ADD if m == 'add' else cairo.OPERATOR_OVER)
    def makeImage(self, w, h, pix):
        import array
        w, h = int(w), int(h); data = bytearray(w*h*4); p = list(pix.values())
        for i in range(w*h):
            r, g, b, a = p[i*4:i*4+4]
            data[i*4+0] = int(b*a*255); data[i*4+1] = int(g*a*255); data[i*4+2] = int(r*a*255); data[i*4+3] = int(a*255)
        s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h, data)
        self.images.append((s, data, w, h)); return len(self.images)-1
    def draw(self, img, x, y, r=0, sx=1, sy=None):
        s, _, w, h = self.images[int(img['handle'])]
        c = self.c; c.save(); c.translate(x, y); c.scale(sx, sx if sy is None else sy)
        pat = cairo.SurfacePattern(s); pat.set_filter(cairo.FILTER_BILINEAR); pat.set_extend(cairo.EXTEND_PAD)
        c.rectangle(0, 0, w, h); c.clip()
        if abs(self.col[0]-1) + abs(self.col[1]-1) + abs(self.col[2]-1) < 1e-6 and img['tinted'] is None:
            c.set_source(pat); c.paint_with_alpha(self.col[3])
        else:
            c.set_source_rgba(*self.col); c.mask(pat)
        c.restore(); c.set_source_rgba(*self.col)
    def newCanvas(self, w, h, dpi=1):
        if not hasattr(self, 'canvases'): self.canvases = []
        sc = dpi*self.px
        s = cairo.ImageSurface(cairo.FORMAT_ARGB32, int(w*sc), int(h*sc)); c = cairo.Context(s); c.scale(sc, sc)
        c.set_line_join(cairo.LINE_JOIN_BEVEL)
        self.canvases.append((s, c, c.get_matrix(), sc)); return len(self.canvases)-1
    def setCanvas(self, i):
        i = int(i)
        if i < 0: self.c = self.main; self.cur_base = self.base
        else:
            if self.c is not None and not hasattr(self, 'main_set'): pass
            self.c = self.canvases[i][1]; self.cur_base = self.canvases[i][2]
    def clear(self, *a):
        self.c.save(); self.c.set_operator(cairo.OPERATOR_CLEAR); self.c.paint(); self.c.restore()
    def origin(self): self.c.set_matrix(self.cur_base)
    def drawCanvas(self, i, x, y):
        s, _, _, sc = self.canvases[int(i)]
        c = self.c; c.save(); c.translate(x, y); c.scale(1/sc, 1/sc); c.set_source_surface(s, 0, 0)
        c.get_source().set_filter(cairo.FILTER_BILINEAR); c.paint(); c.restore(); c.set_source_rgba(*self.col)
    def setFont(self, f): self.font = f
    def _font(self):
        f = self.font
        self.c.select_font_face('Liberation Serif', cairo.FONT_SLANT_ITALIC if f['italic'] else cairo.FONT_SLANT_NORMAL,
                                cairo.FONT_WEIGHT_BOLD if f['bold'] else cairo.FONT_WEIGHT_NORMAL)
        self.c.set_font_size(f['size'])
    def printf(self, text, x, y, limit, align='left'):
        self._font(); c = self.c; asc, desc, hgt = c.font_extents()[:3]
        for i, ln in enumerate(str(text).split('\n')):
            w = c.text_extents(ln)[4]
            ox = (limit-w)/2 if align == 'center' else (limit-w if align == 'right' else 0)
            c.move_to(x+ox, y+asc+i*hgt*1.0); c.set_source_rgba(*self.col); c.show_text(ln)

gfx = Gfx()
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
g = lua.globals(); g.ACT = int(os.environ.get('ACT', '1')); g.HERE = here; g.DIR = game; g.OUT = out; g.PY = lupa.as_attrgetter(gfx)
lua.execute(open(here + '/render.lua').read())
lua.execute(open(here + "/" + (sys.argv[4] if len(sys.argv) > 4 else "fotos.lua")).read())
