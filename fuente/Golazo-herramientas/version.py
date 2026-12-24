"""Estampa la versión (Golazo/version.lua) en la carátula: cover-base.png -> ../Golazo/cover.png
   python3 version.py"""
import os, re
from PIL import Image, ImageDraw, ImageFont
here = os.path.dirname(os.path.abspath(__file__))
ver = re.search(r"'([^']+)'", open(os.path.join(here, '..', 'Golazo', 'version.lua')).read()).group(1)
im = Image.open(os.path.join(here, 'cover-base.png')).convert('RGBA')
font = ImageFont.truetype(os.path.join(here, '..', 'Golazo', 'font', 'baloo2-bold.ttf'), 40)
d = ImageDraw.Draw(im)
s = 'v' + ver
l, t, r, b = d.textbbox((0, 0), s, font=font)
w, h = r - l + 32, 50
x, y = 22, 440
d.rounded_rectangle((x, y, x + w, y + h), 16, fill=(12, 16, 26, 235), outline=(255, 214, 51, 255), width=3)
d.text((x + 16 - l, y + h/2 - (t + b)/2), s, font=font, fill=(255, 255, 255, 255))
im.convert('RGB').save(os.path.join(here, '..', 'Golazo', 'cover.png'))
print('carátula con', s)
