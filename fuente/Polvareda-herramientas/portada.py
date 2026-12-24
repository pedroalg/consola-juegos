"""Carátula: GZ=portada SAL=/tmp RES=1024x1024 sh probar.sh && python3 portada.py /tmp/port2.png"""
import os, re, sys
from PIL import Image, ImageDraw, ImageFont
A = os.path.dirname(os.path.abspath(__file__)); J = os.path.join(A, '..', 'Polvareda')
im = Image.open(sys.argv[1]).convert('RGB').resize((1024, 1024)); d = ImageDraw.Draw(im); F = lambda n: ImageFont.truetype(os.path.join(J, 'font', 'baloo2-bold.ttf'), n)
f = F(206); d.text((512, 146), 'Polvareda', font=f, fill='#ffd138', anchor='mm', stroke_width=16, stroke_fill='#1a0f0b'); 
v = 'v'+re.search(r"'([^']+)'", open(os.path.join(J, 'version.lua')).read()).group(1); d.rounded_rectangle((44, 262, 176, 334), 30, fill='#1a0f0b'); d.text((110, 302), v, font=F(54), fill='#ffffff', anchor='mm')
im.resize((512, 512), Image.LANCZOS).save(os.path.join(J, 'cover.png'))
