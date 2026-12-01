# -*- coding: utf-8 -*-
import sys
import os
import fitz

with open('book_list_thani.txt', 'r', encoding='utf-8') as f:
    lines = [l.strip() for l in f if l.strip()]
src = lines[0]

pages = [int(x) for x in sys.argv[1].split(',')]
out_dir = sys.argv[2] if len(sys.argv) > 2 else 'verify_thani'
os.makedirs(out_dir, exist_ok=True)

doc = fitz.open(src)
for pno in pages:
    page = doc[pno]
    pix = page.get_pixmap(matrix=fitz.Matrix(5, 5))
    pix.save(os.path.join(out_dir, 'p%03d.png' % pno))
doc.close()
print('done')
