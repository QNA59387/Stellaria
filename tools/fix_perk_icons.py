"""Remove the dash sparkle component and center the remaining monochrome mark."""
from collections import deque
from pathlib import Path

from PIL import Image

path = Path(__file__).resolve().parents[1] / "assets/perks/perk_dash.png"
image = Image.open(path).convert("RGBA")
alpha = image.getchannel("A")
pixels = alpha.load()
seen = set()
components = []

for y in range(image.height):
    for x in range(image.width):
        if pixels[x, y] == 0 or (x, y) in seen:
            continue
        queue = deque([(x, y)])
        seen.add((x, y))
        points = []
        while queue:
            px, py = queue.popleft()
            points.append((px, py))
            for nx, ny in ((px - 1, py), (px + 1, py), (px, py - 1), (px, py + 1)):
                if 0 <= nx < image.width and 0 <= ny < image.height and pixels[nx, ny] > 0 and (nx, ny) not in seen:
                    seen.add((nx, ny)); queue.append((nx, ny))
        components.append(points)

components.sort(key=len, reverse=True)
clean = Image.new("RGBA", image.size, (0, 0, 0, 0))
source = image.load(); target = clean.load()
for component in components[:2]:
    for x, y in component:
        target[x, y] = source[x, y]

bounds = clean.getbbox()
if bounds:
    mark = clean.crop(bounds)
    centered = Image.new("RGBA", image.size, (0, 0, 0, 0))
    centered.alpha_composite(mark, ((image.width - mark.width) // 2, (image.height - mark.height) // 2))
    centered.save(path)
print("removed dash sparkle and centered mark")
