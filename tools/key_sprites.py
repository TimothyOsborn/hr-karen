#!/usr/bin/env python3
"""Turn AI-generated character images on flat white or chroma-green (#00FF00) backgrounds into
trimmed, transparent PNGs. Use green for characters with large pure-white areas (e.g. sneakers).

Usage: python3 tools/key_sprites.py SRC_DIR DEST_DIR name[:height] [name[:height] ...]

The background is removed with a flood fill seeded from every border pixel, so white areas
inside a character (shirts, sneakers enclosed by outlines) survive. Output is trimmed to the
character's bounding box and scaled to the requested height in pixels.
"""
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

WHITE_THRESHOLD = 22  # max per-channel distance from a white background
CHROMA_THRESHOLD = 90  # chroma-green backgrounds carry more JPEG noise


def key_out(img: Image.Image) -> Image.Image:
    rgb = np.asarray(img.convert("RGB")).astype(np.int16)
    h, w, _ = rgb.shape
    border = np.concatenate([rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]])
    bg = np.median(border, axis=0)
    is_chroma = bg[1] > 180 and bg[0] < 120 and bg[2] < 120
    threshold = CHROMA_THRESHOLD if is_chroma else WHITE_THRESHOLD
    near_bg = (np.abs(rgb - bg).max(axis=2) <= threshold)

    background = np.zeros((h, w), dtype=bool)
    queue = deque()
    for x in range(w):
        for y in (0, h - 1):
            if near_bg[y, x] and not background[y, x]:
                background[y, x] = True
                queue.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if near_bg[y, x] and not background[y, x]:
                background[y, x] = True
                queue.append((y, x))
    while queue:
        y, x = queue.popleft()
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < h and 0 <= nx < w and near_bg[ny, nx] and not background[ny, nx]:
                background[ny, nx] = True
                queue.append((ny, nx))
    if is_chroma:
        # Chroma green never belongs to a character, so also clear enclosed gaps (fence slats).
        background |= near_bg

    alpha = Image.fromarray(np.where(background, 0, 255).astype(np.uint8))
    # Shrink by one pixel and feather to hide the JPEG halo around the silhouette.
    alpha = alpha.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    if is_chroma:
        # Despill: no channel of a character pixel should out-green its red/blue mix.
        rgb[..., 1] = np.minimum(rgb[..., 1], np.maximum(rgb[..., 0], rgb[..., 2]) + 10)
        img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))
    out = img.convert("RGBA")
    out.putalpha(alpha)
    return out.crop(out.getbbox())


def main() -> None:
    src, dest = Path(sys.argv[1]), Path(sys.argv[2])
    dest.mkdir(parents=True, exist_ok=True)
    for spec in sys.argv[3:]:
        name, _, height = spec.partition(":")
        candidates = [p for p in src.glob(f"{name}.*") if p.suffix.lower() in (".png", ".jpg", ".jpeg")]
        if not candidates:
            raise SystemExit(f"missing source image for {name}")
        sprite = key_out(Image.open(candidates[0]))
        if height:
            target = int(height)
            sprite = sprite.resize((round(sprite.width * target / sprite.height), target), Image.LANCZOS)
        sprite.save(dest / f"{name}.png")
        print(f"{name}: {sprite.size}")


if __name__ == "__main__":
    main()
