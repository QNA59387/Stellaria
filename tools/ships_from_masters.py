"""Builds the ship sprites from the high-resolution pictures on a white background (user's pictures, 2026-10-16).
   usage: python tools/ships_from_masters.py <folder with orion.webp ... piercer.webp> [size]
   Masters (transparent, trimmed, 1024 px) go to assets/ships/masters/; the game sprites assets/ships/ship_<id>.png are
   `size` x `size` (default 1024; any size works, e.g. 256 or 2048) with the ship placed at the same spot for every size."""
import os, sys
from PIL import Image, ImageFilter
folder = sys.argv[1]
size = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
names = ['orion', 'flare', 'splitter', 'titan', 'swift', 'piercer']
for n in names:
    path = os.path.join(folder, n + '.webp')
    if not os.path.exists(path): path = os.path.join('assets/ships/masters', n + '.png')
    if path.endswith('.webp'):
        rgba = Image.open(path).convert('RGBA')
        if rgba.getpixel((3, 3))[3] > 200:
            # No transparency in the file: remove the white background that touches the border.
            im = rgba.convert('RGB')
            w, h = im.size
            px = im.load()
            bg = bytearray(w * h)
            stack = [(x, 0) for x in range(w)] + [(x, h - 1) for x in range(w)] + [(0, y) for y in range(h)] + [(w - 1, y) for y in range(h)]
            while stack:
                x, y = stack.pop()
                if x < 0 or y < 0 or x >= w or y >= h or bg[y * w + x]: continue
                if min(px[x, y]) < 205: continue
                bg[y * w + x] = 1
                stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
            po = rgba.load()
            for y in range(h):
                for x in range(w):
                    if bg[y * w + x]:
                        r, g, b = px[x, y]
                        a = max(0.0, min(1.0, (255 - min(r, g, b)) / 50.0)) ** 2
                        po[x, y] = (r, g, b, int(a * 255))
        box = rgba.split()[3].point(lambda v: 255 if v > 24 else 0).getbbox()
        master = rgba.crop(box)
        scale = 1024.0 / max(master.size)
        master = master.resize((max(1, round(master.width * scale)), max(1, round(master.height * scale))), Image.LANCZOS)
        master.save(f'assets/ships/masters/{n}.png')
    else:
        master = Image.open(path).convert('RGBA')
    # Place into the square sprite: the ship's height is 0.87 of the side, centred a little above the middle.
    k = size * 0.87 / max(master.height, master.width * 0.87 / 0.87)
    k = min(size * 0.97 / master.width, size * 0.87 / master.height)
    sprite = master.resize((max(1, round(master.width * k)), max(1, round(master.height * k))), Image.LANCZOS)
    canvas = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(sprite, ((size - sprite.width) // 2, round(size * 0.46) - sprite.height // 2))
    canvas.save(f'assets/ships/ship_{n}.png')
    print(n, master.size, '->', sprite.size)
