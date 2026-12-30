"""Crops the renders, adds a soft contact shadow and saves square WebP files.  bake_art.py IN OUT"""
import sys, glob, os
from multiprocessing import Pool
from PIL import Image, ImageFilter, ImageDraw, ImageEnhance
src, dst = sys.argv[1:3]


def bake(f):
    n = os.path.basename(f)[:-4]
    im = Image.open(f).convert('RGBA')
    im = im.crop(im.getchannel('A').point(lambda a: 255 if a > 8 else 0).getbbox())
    im = ImageEnhance.Brightness(ImageEnhance.Color(im).enhance(1.32)).enhance(1.07)
    w, h = im.size
    side = int(max(w, h) * 1.1)
    out = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    x, y = (side - w) // 2, (side - h) // 2 - int(side * .015)
    sh = Image.new('L', (side, side), 0)
    ew, eh = w * .84, max(h * .09, side * .06)
    cy = y + h - eh * .45
    ImageDraw.Draw(sh).ellipse([side/2 - ew/2, cy - eh/2, side/2 + ew/2, cy + eh/2], fill=95)
    sh = sh.filter(ImageFilter.GaussianBlur(side * .022))
    dark = Image.new('RGBA', (side, side), (18, 24, 60, 0)); dark.putalpha(sh)
    out.alpha_composite(dark); out.alpha_composite(im, (x, y))
    px = 640 if n in ('hero',) else 420
    out.resize((px, px), Image.LANCZOS).save(f'{dst}/{n}.webp', quality=90, method=3)


if __name__ == '__main__':
    with Pool() as p:
        p.map(bake, sorted(glob.glob(src + '/*.png')))
