# Carátula: python3 caratula.py /tmp/s/k3.png   (antes: RES=1024x1024 SAL=/tmp/s GZ=caratula sh probar.sh)
import re, sys, os
from PIL import Image, ImageDraw, ImageFont
J = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Candela')
ver = re.search(r"'([\d.]+)'", open(J+'/version.lua').read()).group(1)
im = Image.open(sys.argv[1]).convert('RGB').crop((280, 260, 1024, 1004)).resize((1024, 1024), Image.LANCZOS)
v = Image.new('L', (1, 1024)); v.putdata([int(max(0, 1-y/420)*150) for y in range(1024)])
im.paste((16, 34, 52), (0, 0), v.resize((1024, 1024)))
d = ImageDraw.Draw(im); F = lambda t: ImageFont.truetype(J+'/font/baloo2-bold.ttf', t)
d.text((512, 235), 'Candela', font=F(270), fill='#ffffff', anchor='ms', stroke_width=16, stroke_fill='#14283a')
d.text((512, 330), 'Versión '+ver, font=F(76), fill='#ffc93c', anchor='ms', stroke_width=9, stroke_fill='#14283a')
im.resize((512, 512), Image.LANCZOS).save(J+'/cover.png')
