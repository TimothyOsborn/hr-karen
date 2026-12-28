#!/usr/bin/env python3
"""Recolour Karen's cardigan in a flat key-art image (lilac background left alone): flood-fill the
violet mask from seed points inside the cardigan, then apply recolor_cardigan's chartreuse swap.

Usage: tools/recolor_title.py SRC DEST x,y [x,y ...]
"""
import sys
from collections import deque
import numpy as np
from PIL import Image
from recolor_cardigan import rgb_to_hsv, hsv_to_rgb, TARGET_HUE


def main():
    src, dest, *seeds = sys.argv[1:]
    im = Image.open(src).convert("RGB")
    a = np.asarray(im).astype(np.float64) / 255.0
    h, s, v = rgb_to_hsv(a)
    hd = h * 360.0
    mask = (hd > 235) & (hd < 300) & (s > 0.10) & (v > 0.38)
    H, W = mask.shape
    fill = np.zeros_like(mask)
    q = deque()
    for sd in seeds:
        x, y = (int(n) for n in sd.split(","))
        if mask[y, x]:
            fill[y, x] = True
            q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < H and 0 <= nx < W and mask[ny, nx] and not fill[ny, nx]:
                fill[ny, nx] = True
                q.append((ny, nx))
    rgb = hsv_to_rgb(np.full_like(h, TARGET_HUE), np.clip(s * 1.9 + 0.25, 0, 0.95), np.clip(v * 1.02 + 0.04, 0, 1))
    out = a.copy()
    out[fill] = rgb[fill]
    Image.fromarray((out * 255).round().astype(np.uint8), "RGB").save(dest, quality=92)
    print(dest, int(fill.sum()), "pixels")


if __name__ == "__main__":
    main()
