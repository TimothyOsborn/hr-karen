#!/usr/bin/env python3
"""Turn AI-generated character images on flat white or chroma-green (#00FF00) backgrounds into
trimmed, transparent PNGs. Use green for characters with large pure-white areas (e.g. sneakers).

Usage: python3 tools/key_sprites.py SRC_DIR DEST_DIR name[:height[:speck_ratio]] ...

The background is removed with a flood fill seeded from every border pixel, so white areas
inside a character (shirts, sneakers enclosed by outlines) survive. Output is trimmed to the
character's bounding box and scaled to the requested height in pixels. Detached blobs smaller
than speck_ratio (default 0.008) of the main body are dropped; raise it for renders with stray
confetti around the character.
"""
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

WHITE_THRESHOLD = 22  # max per-channel distance from a white background
CHROMA_THRESHOLD = 90  # chroma-green backgrounds carry more JPEG noise


def key_out(img: Image.Image, speck_ratio: float = 0.008) -> Image.Image:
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
    background |= _detached_specks(~background, speck_ratio)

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


def _detached_specks(fg: np.ndarray, keep_ratio: float = 0.008) -> np.ndarray:
    """Foreground blobs much smaller than the largest one (stray confetti the generator adds
    around a character). Returns them as a mask so they can be cleared."""
    h, w = fg.shape
    labels = np.zeros((h, w), dtype=np.int32)
    sizes = [0]
    for y0, x0 in zip(*np.nonzero(fg)):
        if labels[y0, x0]:
            continue
        n = len(sizes)
        labels[y0, x0] = n
        queue, size = deque([(y0, x0)]), 0
        while queue:
            y, x = queue.popleft()
            size += 1
            for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= ny < h and 0 <= nx < w and fg[ny, nx] and not labels[ny, nx]:
                    labels[ny, nx] = n
                    queue.append((ny, nx))
        sizes.append(size)
    sizes = np.array(sizes)
    small = sizes < sizes.max() * keep_ratio
    small[0] = False
    return small[labels]


def main() -> None:
    src, dest = Path(sys.argv[1]), Path(sys.argv[2])
    dest.mkdir(parents=True, exist_ok=True)
    for spec in sys.argv[3:]:
        name, _, rest = spec.partition(":")
        height, _, specks = rest.partition(":")
        candidates = [p for p in src.glob(f"{name}.*") if p.suffix.lower() in (".png", ".jpg", ".jpeg")]
        if not candidates:
            raise SystemExit(f"missing source image for {name}")
        sprite = key_out(Image.open(candidates[0]), float(specks) if specks else 0.008)
        if height:
            target = int(height)
            sprite = sprite.resize((round(sprite.width * target / sprite.height), target), Image.LANCZOS)
        sprite.save(dest / f"{name}.png")
        print(f"{name}: {sprite.size}")


if __name__ == "__main__":
    main()
