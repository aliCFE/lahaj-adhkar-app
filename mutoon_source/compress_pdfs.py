# -*- coding: utf-8 -*-
"""Compress the 6 mutoon PDFs (lossless cleanup, no image downsampling) and
write them into the Flutter app's assets/mutoon/pdfs/ folder with plain
ASCII names. Source paths are read from book_list.txt (not hardcoded here)
to avoid Arabic-literal encoding issues when this script is invoked through
the shell tool."""
import fitz
import os

OUT_DIR = r"C:\Users\Oak Leaf\.claude\Test\adhkar-app\assets\mutoon\pdfs"

with open("book_list.txt", "r", encoding="utf-8") as f:
    paths = [l.strip() for l in f if l.strip()]

# book_list.txt order: awwal, thalith, thani, khamis, rabi, tamhidi
NAMES = ["awwal", "thalith", "thani", "khamis", "rabi", "tamhidi"]

os.makedirs(OUT_DIR, exist_ok=True)
total_orig = 0
total_new = 0
for name, src in zip(NAMES, paths):
    out = os.path.join(OUT_DIR, f"{name}.pdf")
    doc = fitz.open(src)
    doc.save(out, garbage=4, deflate=True, clean=True, deflate_fonts=True, deflate_images=True)
    o = os.path.getsize(src)
    n = os.path.getsize(out)
    total_orig += o
    total_new += n
    print(f"{name}: {o/1e6:.2f} MB -> {n/1e6:.2f} MB ({100*n/o:.0f}%) pages={doc.page_count}")
print(f"TOTAL {total_orig/1e6:.1f} MB -> {total_new/1e6:.1f} MB")
