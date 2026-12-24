"""Carátula: Bigotes saltando sobre la ciudad. python3 caratula.py fondos/ ../../Bigotes/cover.png"""
from bichos import *
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import cv2
fo, out = sys.argv[1:3]; setup(64); r = gato(); A = an_gato(); pose_gato(r, A['jump']['f'](.8)); sun((60, 0, 150), '#ffb060', 4, .2); c = shot(-1.45, 1.45, -.45, 2.25, ppt=190, tilt=radians(5))
W = 512; y, x = np.mgrid[0:W, 0:W].astype(np.float32)/W; sky = np.stack([np.interp(y, [0, 1], [a, b]) for a, b in ((14, 88), (22, 84), (52, 150))], 2)
d = np.hypot(x-.62, y-.42); sky += (np.exp(-np.maximum(d-.25, 0)*7)[..., None]*np.array([120, 104, 84])); m = np.clip((.25-d)*200, 0, 1)[..., None]; sky = sky*(1-m)+np.array([255, 232, 184])*m*(1-.18*np.clip(d/.25, 0, 1)[..., None]**2)
im = cv2.imread(fo+'/ciudad_lejos.png')[..., ::-1].astype(np.float32); z = cv2.imread(fo+'/ciudad_lejos_z.png', 0).astype(np.float32)/255
im, z = im[:, 1000:1000+900], z[:, 1000:1000+900]; h = int(912*W/900); im = cv2.resize(im, (W, h), interpolation=cv2.INTER_AREA); z = cv2.resize(z, (W, h), interpolation=cv2.INTER_AREA); a = np.clip(z/.24, 0, 1)[..., None]; n = np.clip((z-.25)/.75, 0, 1)[..., None]
top = 150; hh = W-top; f = .72-.5*n; L = im*np.array([.9, 1.0, 1.5])*1.5; L = L*(1-f)+np.array([78, 92, 158])*f; sky[top:] = sky[top:]*(1-a[:hh])+L[:hh]*a[:hh]
base = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8)).convert('RGBA'); cat = Image.fromarray(cv2.cvtColor(c, cv2.COLOR_BGRA2RGBA)); cat = cat.crop(cat.getbbox()); k = 330/cat.height; cat = cat.resize((int(cat.width*k), 330), Image.LANCZOS)
gl = Image.new('RGBA', base.size, (255, 180, 90, 0)); al = Image.new('L', base.size, 0); p = (W//2-cat.width//2-6, 108); al.paste(cat.split()[3], p); gl.putalpha(al.filter(ImageFilter.GaussianBlur(16)).point(lambda v: int(v*.55))); base.alpha_composite(gl); base.alpha_composite(cat, p)
dr = ImageDraw.Draw(base); F = ImageFont.truetype(os.path.dirname(out)+'/font/baloo2-bold.ttf', 112); b = dr.textbbox((0, 0), 'Bigotes', font=F); dr.text(((W-b[2]+b[0])//2-b[0], 4-b[1]//2), 'Bigotes', font=F, fill='#ffb054', stroke_width=9, stroke_fill='#140c2c'); base.convert('RGB').save(out)
