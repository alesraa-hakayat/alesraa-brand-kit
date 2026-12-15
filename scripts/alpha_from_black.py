#!/usr/bin/env python3
"""ألفا نضيفة من صور الكروت المعتمدة (خلفيتها سودة).

بنعمل فلود-فيل من أطراف الصورة على البكسلات القريبة من الأسود بس،
عشان الأوت لاين الغامق والجلو اللي حوالين البادج يفضلوا سليمين.
الكولوركي بياكل الأوت لاين، وده اللي بنتجنبه هنا.

usage: python3 alpha_from_black.py in.jpg out.png [tolerance] [feather_px]
"""
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageFilter


def alpha_from_black(src, dst, tol=26, feather=1):
    im = Image.open(src).convert("RGB")
    a = np.asarray(im).astype(np.int16)
    h, w, _ = a.shape
    near_black = (a[:, :, 0] <= tol) & (a[:, :, 1] <= tol) & (a[:, :, 2] <= tol)

    seen = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if near_black[y, x] and not seen[y, x]:
                seen[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if near_black[y, x] and not seen[y, x]:
                seen[y, x] = True
                q.append((y, x))

    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and near_black[ny, nx]:
                seen[ny, nx] = True
                q.append((ny, nx))

    alpha = Image.fromarray(np.where(seen, 0, 255).astype(np.uint8), "L")
    if feather:
        alpha = alpha.filter(ImageFilter.GaussianBlur(feather))
    out = im.convert("RGBA")
    out.putalpha(alpha)
    out.save(dst)
    return dst


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    tol = int(sys.argv[3]) if len(sys.argv) > 3 else 26
    feather = float(sys.argv[4]) if len(sys.argv) > 4 else 1
    print(alpha_from_black(sys.argv[1], sys.argv[2], tol, feather))
