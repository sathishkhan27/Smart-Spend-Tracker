"""Generates the festival launcher icons (Android) from assets/brand/logo.png.

Every festival icon keeps the app's own logo, fully visible, on a festive
background with a small festival emblem in the corner.

Run: python3 -I tool/make_festival_icons.py
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.join(HERE, '..')
RES = os.path.join(PROJECT, 'android', 'app', 'src', 'main', 'res')
logo = Image.open(os.path.join(PROJECT, 'assets', 'brand', 'logo.png')).convert('RGBA')

S = 1024  # master size


def gradient(top, bottom, size=S):
    img = Image.new('RGBA', (size, size))
    d = ImageDraw.Draw(img)
    for y in range(size):
        t = y / (size - 1)
        d.line([(0, y), (size, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,))
    return img


def rounded(img, radius):
    m = Image.new('L', img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius=radius, fill=255)
    out = Image.new('RGBA', img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), m)
    return out


def star(d, cx, cy, r, fill, points=5, inner=0.45, rot=-90):
    pts = []
    for i in range(points * 2):
        a = math.radians(rot + i * 180 / points)
        rr = r if i % 2 == 0 else r * inner
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    d.polygon(pts, fill=fill)


def flame(d, cx, base, h):
    d.polygon([(cx, base - h), (cx + h * 0.36, base - h * 0.3), (cx + h * 0.22, base), (cx - h * 0.22, base), (cx - h * 0.36, base - h * 0.3)], fill=(255, 143, 0))
    d.ellipse([cx - h * 0.3, base - h * 0.62, cx + h * 0.3, base + h * 0.02], fill=(255, 143, 0))
    d.ellipse([cx - h * 0.15, base - h * 0.4, cx + h * 0.15, base - h * 0.02], fill=(255, 245, 157))


# ---- emblems: drawn inside a 300px badge centred on (cx, cy) ----

def e_pongal(d, cx, cy):
    for i in range(9):  # rising sun rays
        a = math.radians(200 + i * 17.5)
        d.line([(cx + 62 * math.cos(a), cy - 20 + 62 * math.sin(a)), (cx + 100 * math.cos(a), cy - 20 + 100 * math.sin(a))], fill=(255, 241, 181), width=10)
    d.ellipse([cx - 78, cy - 34, cx + 78, cy + 96], fill=(181, 84, 28))  # pot
    d.rounded_rectangle([cx - 56, cy - 62, cx + 56, cy - 30], radius=12, fill=(141, 74, 43))
    for dx in (-44, -15, 15, 44):  # milk boiling over
        d.ellipse([cx + dx - 24, cy - 92, cx + dx + 24, cy - 44], fill=(255, 255, 255))
    for dx in (-36, 0, 36):
        d.ellipse([cx + dx - 7, cy + 12, cx + dx + 7, cy + 26], fill=(255, 255, 255))


def e_tamil_new_year(d, cx, cy):
    for i in range(8):  # kolam rosette
        a = math.radians(i * 45)
        px, py = cx + 62 * math.cos(a), cy + 62 * math.sin(a)
        d.ellipse([px - 34, py - 34, px + 34, py + 34], outline=(255, 255, 255), width=9)
    d.ellipse([cx - 30, cy - 30, cx + 30, cy + 30], fill=(245, 197, 66))
    star(d, cx, cy, 20, (15, 81, 50), points=8, inner=0.55)


def e_deepavali(d, cx, cy):
    d.pieslice([cx - 92, cy - 40, cx + 92, cy + 110], 0, 180, fill=(181, 84, 28))  # lamp bowl
    d.ellipse([cx - 92, cy + 20, cx + 92, cy + 50], fill=(141, 60, 20))
    d.ellipse([cx - 70, cy + 26, cx + 70, cy + 44], fill=(255, 213, 79))
    flame(d, cx, cy + 30, 122)


def e_eid(d, cx, cy):
    d.ellipse([cx - 88, cy - 88, cx + 88, cy + 88], fill=(247, 231, 166))
    d.ellipse([cx - 48, cy - 98, cx + 110, cy + 60], fill=(14, 91, 63))  # cut → crescent
    star(d, cx + 44, cy - 14, 36, (247, 231, 166))


def e_christmas(d, cx, cy):
    for (top, half, bottom) in ((-96, 52, -26), (-50, 76, 34), (-4, 98, 92)):
        d.polygon([(cx, cy + top), (cx + half, cy + bottom), (cx - half, cy + bottom)], fill=(46, 160, 67))
    d.rectangle([cx - 16, cy + 92, cx + 16, cy + 116], fill=(109, 76, 65))
    star(d, cx, cy - 98, 28, (255, 213, 79))
    for (dx, dy, col) in ((-26, 12, (229, 57, 53)), (30, 52, (255, 235, 59)), (-40, 70, (41, 182, 246)), (8, -22, (255, 128, 171))):
        d.ellipse([cx + dx - 11, cy + dy - 11, cx + dx + 11, cy + dy + 11], fill=col)


def e_new_year(d, cx, cy):
    for i in range(14):  # firework burst
        a = math.radians(i * 360 / 14)
        col = [(255, 209, 102), (255, 107, 157), (77, 208, 225)][i % 3]
        d.line([(cx + 36 * math.cos(a), cy + 36 * math.sin(a)), (cx + 92 * math.cos(a), cy + 92 * math.sin(a))], fill=col, width=11)
        px, py = cx + 108 * math.cos(a), cy + 108 * math.sin(a)
        d.ellipse([px - 8, py - 8, px + 8, py + 8], fill=col)
    star(d, cx, cy, 34, (255, 255, 255), points=4, inner=0.35)


# name → (background top, bottom, badge colour, ring colour, emblem)
FESTIVALS = {
    'pongal': ((255, 233, 168), (255, 157, 46), (255, 138, 0), (46, 125, 50), e_pongal),
    'tamil_new_year': ((30, 125, 79), (15, 81, 50), (15, 81, 50), (245, 197, 66), e_tamil_new_year),
    'deepavali': ((100, 65, 165), (42, 8, 69), (74, 20, 110), (255, 179, 0), e_deepavali),
    'eid': ((27, 138, 90), (14, 91, 63), (14, 91, 63), (247, 231, 166), e_eid),
    'christmas': ((198, 40, 40), (120, 20, 24), (11, 61, 46), (255, 255, 255), e_christmas),
    'new_year': ((58, 28, 113), (11, 16, 38), (11, 16, 38), (255, 209, 102), e_new_year),
}


def artwork(name, scale=1.0):
    """The app logo with a ring and the festival badge, on a transparent
    SxS canvas, shrunk by [scale] about the centre."""
    _, _, badge_col, ring, emblem = FESTIVALS[name]
    art = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    tile = 640
    x0 = y0 = (S - tile) // 2 - 36
    # Soft shadow, ring, then the logo itself (never covered except by the corner badge).
    sh = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([x0 - 6, y0 + 14, x0 + tile + 6, y0 + tile + 30], radius=150, fill=(0, 0, 0, 90))
    art.alpha_composite(sh.filter(ImageFilter.GaussianBlur(22)))
    ImageDraw.Draw(art).rounded_rectangle([x0 - 22, y0 - 22, x0 + tile + 22, y0 + tile + 22], radius=164, fill=ring + (255,))
    art.alpha_composite(rounded(logo.resize((tile, tile), Image.LANCZOS), 142), (x0, y0))
    # Badge at the bottom-right corner of the logo.
    cx, cy, r = x0 + tile - 40, y0 + tile - 40, 172
    d = ImageDraw.Draw(art)
    d.ellipse([cx - r - 16, cy - r - 16, cx + r + 16, cy + r + 16], fill=ring + (255,))
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=badge_col + (255,))
    emblem(d, cx, cy)
    if scale != 1.0:
        n = int(S * scale)
        small = art.resize((n, n), Image.LANCZOS)
        art = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        art.alpha_composite(small, ((S - n) // 2, (S - n) // 2))
    return art


def full(name):
    top, bottom, *_ = FESTIVALS[name]
    img = gradient(top, bottom)
    img.alpha_composite(artwork(name, 0.9))
    return img


def masked(img, size, round_=False):
    big = img.resize((size * 4, size * 4), Image.LANCZOS)
    m = Image.new('L', big.size, 0)
    d = ImageDraw.Draw(m)
    if round_:
        d.ellipse([0, 0, big.size[0] - 1, big.size[1] - 1], fill=255)
    else:
        d.rounded_rectangle([0, 0, big.size[0] - 1, big.size[1] - 1], radius=big.size[0] * 0.22, fill=255)
    out = Image.new('RGBA', big.size, (0, 0, 0, 0))
    out.paste(big, (0, 0), m)
    return out.resize((size, size), Image.LANCZOS)


XML = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_{n}_background" />
    <foreground android:drawable="@mipmap/ic_launcher_{n}_foreground" />
</adaptive-icon>
'''

preview = Image.new('RGB', (len(FESTIVALS) * 280 + 20, 300), (236, 239, 244))
for i, name in enumerate(FESTIVALS):
    top, bottom, *_ = FESTIVALS[name]
    whole = full(name)
    # Adaptive foreground: everything inside the central safe zone (66/108).
    fg = artwork(name, 0.6)
    bg = gradient(top, bottom)
    for dens, f in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
        d = os.path.join(RES, f'mipmap-{dens}')
        masked(whole, int(48 * f)).save(os.path.join(d, f'ic_launcher_{name}.png'))
        masked(whole, int(48 * f), round_=True).save(os.path.join(d, f'ic_launcher_{name}_round.png'))
        fg.resize((int(108 * f),) * 2, Image.LANCZOS).save(os.path.join(d, f'ic_launcher_{name}_foreground.png'))
        bg.resize((int(108 * f),) * 2, Image.LANCZOS).convert('RGB').save(os.path.join(d, f'ic_launcher_{name}_background.png'))
    # The same picture for the logo inside the app (AppLogo rounds its corners).
    inapp = os.path.join(PROJECT, 'assets', 'brand', 'festival')
    os.makedirs(inapp, exist_ok=True)
    whole.resize((512, 512), Image.LANCZOS).convert('RGB').save(os.path.join(inapp, f'{name}.png'), optimize=True)
    any_ = os.path.join(RES, 'mipmap-anydpi-v26')
    for suffix in ('', '_round'):
        open(os.path.join(any_, f'ic_launcher_{name}{suffix}.xml'), 'w').write(XML.format(n=name))
    preview.paste(masked(whole, 260), (20 + i * 280, 20), masked(whole, 260))

out = os.environ.get('ICON_PREVIEW')
if out:
    preview.save(out)
print('done', list(FESTIVALS))
