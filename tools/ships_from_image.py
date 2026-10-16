"""Cuts the six ship pictures out of the ChatGPT sheet (user choice 2026-10-16) into transparent sprites for assets/ships/."""
import sys
from PIL import Image, ImageFilter
src = sys.argv[1]
sheet = Image.open(src).convert('RGB')
names = ['orion', 'flare', 'splitter', 'titan', 'swift', 'piercer']
cols = [10, 164, 320]; rows = [8, 155]
W, H = 146, 140
out_imgs = []
for i, n in enumerate(names):
    x0 = cols[i % 3]; y0 = rows[i // 3]
    box = (x0 + 9, y0 + 8, x0 + W - 9, y0 + 114)
    tile = sheet.crop(box)
    w, h = tile.size
    px = tile.load()
    # Background = dark pixels connected to the border of the crop (the dark parts inside the ship stay).
    bg = [[False] * w for _ in range(h)]
    stack = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
    while stack:
        x, y = stack.pop()
        if x < 0 or y < 0 or x >= w or y >= h or bg[y][x]: continue
        if max(px[x, y]) >= 105: continue
        bg[y][x] = True
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    rgba = Image.new('RGBA', (w, h))
    po = rgba.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            po[x, y] = (r, g, b, 0 if bg[y][x] else 255)
    alpha = rgba.split()[3].filter(ImageFilter.GaussianBlur(0.7))
    rgba.putalpha(alpha)
    # drop stray specks: keep only what is near the biggest blob by trimming to the alpha bounding box of strong pixels
    strong = rgba.split()[3].point(lambda v: 255 if v > 200 else 0)
    bbox = strong.getbbox()
    rgba = rgba.crop(bbox)
    out_imgs.append(rgba)
    print(n, rgba.size)
# compose each into a 256x256 sprite: the ship spans ~54 units (216 px) tall, centred around forward +8 (pixel y 118)
for n, im in zip(names, out_imgs):
    scale = min(444.0 / im.height, 492.0 / im.width)
    big = im.resize((max(1, int(im.width * scale)), max(1, int(im.height * scale))), Image.LANCZOS).filter(ImageFilter.UnsharpMask(radius=2.0, percent=110, threshold=2))
    canvas = Image.new('RGBA', (512, 512), (0, 0, 0, 0))
    canvas.alpha_composite(big, ((512 - big.width) // 2, 236 - big.height // 2))
    canvas.save(f'assets/ships/ship_{n}.png')
sheet_out = Image.new('RGBA', (1536, 1024), (6, 10, 22, 255))
for i, n in enumerate(names):
    sheet_out.alpha_composite(Image.open(f'assets/ships/ship_{n}.png'), ((i % 3) * 512, (i // 3) * 512))
sheet_out.convert('RGB').save('validation/20261016-ship-sprites-chatgpt.png')
