#!/usr/bin/env python3
"""Recolour Karen's lilac cardigan (and the other lilac/violet bits of her outfit) to acid chartreuse,
so she stops blending into the lilac world and UI. Works on keyed sprites in place.

Usage: tools/recolor_cardigan.py SRC.png [DEST.png] [--box x0,y0,x1,y1]
Only violet pixels (hue 240-295 deg, some saturation, not the dark plum outline) inside the optional
box change; lightness is kept so the cel shading survives.
"""
import sys
import numpy as np
from PIL import Image

TARGET_HUE = 72.0 / 360.0  # acid chartreuse


def rgb_to_hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rc = np.where(m, (mx - r) / np.where(m, d, 1), 0)
    gc = np.where(m, (mx - g) / np.where(m, d, 1), 0)
    bc = np.where(m, (mx - b) / np.where(m, d, 1), 0)
    h = np.where(r == mx, bc - gc, np.where(g == mx, 2.0 + rc - bc, 4.0 + gc - rc))
    h = np.where(m, (h / 6.0) % 1.0, 0)
    s = np.where(mx > 1e-6, d / np.where(mx > 1e-6, mx, 1), 0)
    return h, s, mx


def hsv_to_rgb(h, s, v):
    i = np.floor(h * 6.0).astype(int) % 6
    f = h * 6.0 - np.floor(h * 6.0)
    p = v * (1 - s)
    q = v * (1 - s * f)
    t = v * (1 - s * (1 - f))
    out = np.zeros(h.shape + (3,))
    for k, (r, g, b) in enumerate([(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]):
        sel = i == k
        out[sel, 0] = r[sel]
        out[sel, 1] = g[sel]
        out[sel, 2] = b[sel]
    return out


def recolor(src, dest, box=None):
    im = Image.open(src).convert("RGBA")
    a = np.asarray(im).astype(np.float64) / 255.0
    h, s, v = rgb_to_hsv(a[..., :3])
    hd = h * 360.0
    mask = (hd > 240) & (hd < 295) & (s > 0.12) & (v > 0.4) & (a[..., 3] > 0.02)
    if box:
        x0, y0, x1, y1 = box
        region = np.zeros_like(mask)
        region[y0:y1, x0:x1] = True
        mask &= region
    nh = np.full_like(h, TARGET_HUE)
    ns = np.clip(s * 1.9 + 0.25, 0, 0.95)
    nv = np.clip(v * 1.02 + 0.04, 0, 1)
    rgb = hsv_to_rgb(nh, ns, nv)
    out = a.copy()
    out[mask, :3] = rgb[mask]
    Image.fromarray((out * 255).round().astype(np.uint8), "RGBA").save(dest)
    return int(mask.sum())


if __name__ == "__main__":
    args = [x for x in sys.argv[1:] if not x.startswith("--box")]
    box = None
    for x in sys.argv[1:]:
        if x.startswith("--box"):
            box = tuple(int(n) for n in x.split("=", 1)[1].split(","))
    src = args[0]
    dest = args[1] if len(args) > 1 else src
    print(dest, recolor(src, dest, box), "pixels")
