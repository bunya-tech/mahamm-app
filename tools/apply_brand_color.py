#!/usr/bin/env python3
"""Regenerate every brand asset from one colour pair.

Usage:  python3 tools/apply_brand_color.py BASE_HEX DEEP_HEX [--apply]

Without --apply it only renders a preview under /tmp/brand-preview-<base>/.
With --apply it rewrites the assets in the repo (launcher icons, adaptive
icon layers, splash drawables, web icons, brand assets) and the colour
constants in lib/theme/app_theme.dart.
"""
import os
import re
import sys
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, 'android/app/src/main/res')


def hx(c):
    c = c.lstrip('#')
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def gradient(size, c1, c2, radius=0):
    w, h = size
    base = Image.new('RGB', (w, h), c1)
    d = ImageDraw.Draw(base)
    for y in range(h):
        t = y / max(1, h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)))
    if radius:
        mask = Image.new('L', (w, h), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, w - 1, h - 1], radius=radius, fill=255)
        out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        out.paste(base, (0, 0), mask)
        return out
    return base.convert('RGBA')


def mark(px, color=(255, 255, 255, 255)):
    """The brand glyph: ring with a gap + check, white by default."""
    S = px * 4
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    W = int(S * 0.085)
    m = int(S * 0.10)
    d.arc((m, m, S - m, S - m), start=-60, end=285, fill=color, width=W)
    p1, p2, p3 = (S * 0.33, S * 0.52), (S * 0.45, S * 0.66), (S * 0.70, S * 0.34)
    d.line([p1, p2, p3], fill=color, width=int(W * 1.15), joint='curve')
    for p in (p1, p3):
        r = W * 0.575
        d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=color)
    return img.resize((px, px), Image.LANCZOS)


def tile(px, c1, c2, mark_ratio=0.62):
    """Rounded brand tile with the white mark inside."""
    icon = gradient((px, px), c1, c2, radius=int(px * 0.22))
    m = mark(int(px * mark_ratio))
    off = (px - m.width) // 2
    icon.alpha_composite(m, (off, off))
    return icon


def build(c1, c2, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    made = []

    def save(img, path):
        if path.startswith('../'):
            full = os.path.normpath(os.path.join(ROOT, path[3:]))
        else:
            full = os.path.join(out_dir, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        img.save(full)
        made.append(path)

    # launcher icons
    for dpi, px in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
        save(tile(px, c1, c2), f'mipmap-{dpi}/ic_launcher.png')
        # adaptive foreground: 108dp canvas, mark at ~46% of the canvas
        canvas = 108 * {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}[dpi]
        canvas = int(canvas)
        fg = Image.new('RGBA', (canvas, canvas), (0, 0, 0, 0))
        mk = mark(int(canvas * 0.46))
        fg.alpha_composite(mk, ((canvas - mk.width) // 2, (canvas - mk.height) // 2))
        save(fg, f'mipmap-{dpi}/ic_launcher_foreground.png')
        save(gradient((canvas, canvas), c1, c2), f'mipmap-{dpi}/ic_launcher_background.png')

    # native splash: solid brand field, no mark (the Flutter Lottie draws it)
    for dpi, (w, h) in {'mdpi': (480, 800), 'hdpi': (720, 1280), 'xhdpi': (960, 1600),
                        'xxhdpi': (1440, 2400), 'xxxhdpi': (1920, 3200)}.items():
        save(gradient((w, h), c1, c2), f'drawable-{dpi}/splash.png')
        # android 12+ icon layer stays transparent: background comes from styles.xml
        for d in (f'drawable-{dpi}', f'drawable-night-{dpi}'):
            save(Image.new('RGBA', (int(w * 0.65), int(w * 0.65)), (0, 0, 0, 0)), f'{d}/android12splash.png')

    # web icons
    save(tile(192, c1, c2), '../web/icons/Icon-192.png')
    save(tile(512, c1, c2), '../web/icons/Icon-512.png')
    save(tile(192, c1, c2, 0.70), '../web/icons/Icon-maskable-192.png')
    save(tile(512, c1, c2, 0.70), '../web/icons/Icon-maskable-512.png')
    save(tile(64, c1, c2), '../web/favicon.png')
    # brand assets used inside the app
    save(tile(512, c1, c2), '../assets/brand/icon_512.png')
    save(tile(1254, c1, c2), '../assets/brand/splash_logo.png')
    return made


def patch_theme(c1, c2):
    path = os.path.join(ROOT, 'lib/theme/app_theme.dart')
    src = open(path).read()
    base = '#%02X%02X%02X' % c1
    deep = '#%02X%02X%02X' % c2
    src = re.sub(r"static const violet = Color\(0xFF[0-9A-Fa-f]{6}\);",
                 f"static const violet = Color(0xFF{base[1:]});", src)
    src = re.sub(r"static const green135 = LinearGradient\(\s*colors: \[Color\(0xFF[0-9A-Fa-f]{6}\), Color\(0xFF[0-9A-Fa-f]{6}\)\]",
                 f"static const green135 = LinearGradient(\n    colors: [Color(0xFF{base[1:]}), Color(0xFF{deep[1:]})]", src)
    open(path, 'w').write(src)

    styles = os.path.join(RES, 'values-v31/styles.xml')
    for p in (styles, os.path.join(RES, 'values-night-v31/styles.xml')):
        s = open(p).read()
        s = re.sub(r'(android:windowSplashScreen(?:Icon)?Background">)#[0-9A-Fa-f]{6}<', r'\g<1>' + deep + '<', s)
        open(p, 'w').write(s)
    colors = os.path.join(RES, 'values/colors.xml')
    if os.path.exists(colors):
        s = open(colors).read()
        s = re.sub(r'(ic_launcher_background">)#[0-9A-Fa-f]{6}<', r'\g<1>' + deep + '<', s)
        open(colors, 'w').write(s)


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 1
    c1, c2 = hx(sys.argv[1]), hx(sys.argv[2])
    apply = '--apply' in sys.argv
    out = RES if apply else f"/tmp/brand-preview-{sys.argv[1].lstrip('#')}"
    made = build(c1, c2, out)
    if apply:
        patch_theme(c1, c2)
    print(('applied' if apply else 'preview'), out, len(made), 'files')
    return 0


if __name__ == '__main__':
    sys.exit(main())
