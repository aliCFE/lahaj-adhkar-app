# -*- coding: utf-8 -*-
import os
import fitz
from PIL import Image

with open('book_list_thani.txt', 'r', encoding='utf-8') as f:
    lines = [l.strip() for l in f if l.strip()]
src = lines[0]

out_dir = 'grids_thani'
os.makedirs(out_dir, exist_ok=True)

doc = fitz.open(src)
n = doc.page_count

zoom = 3
mat = fitz.Matrix(zoom, zoom)

pix0 = doc[0].get_pixmap(matrix=mat)
pw, ph = pix0.width, pix0.height

cols, rows = 3, 3
per_grid = cols * rows

grid_count = 0
for start in range(0, n, per_grid):
    pages = list(range(start, min(start + per_grid, n)))
    canvas = Image.new('RGB', (pw * cols, ph * rows), 'white')
    for i, pno in enumerate(pages):
        pix = doc[pno].get_pixmap(matrix=mat)
        img = Image.frombytes('RGB', (pix.width, pix.height), pix.samples)
        r, c = divmod(i, cols)
        canvas.paste(img, (c * pw, r * ph))
    canvas.save(os.path.join(out_dir, 'grid_%03d.png' % grid_count))
    grid_count += 1

doc.close()
with open('render_thani_result.txt', 'w', encoding='utf-8') as f:
    f.write('pages: %d\n' % n)
    f.write('grids: %d\n' % grid_count)
print('OK')
