"""Puts several screenshots on one sheet: python3 tools/sheet.py out.png a b c d"""
import sys
from PIL import Image
names = sys.argv[2:]
w, h = 960, 540
rows = (len(names) + 1) // 2
sheet = Image.new("RGB", (w * 2, h * rows))
for i, n in enumerate(names):
    path = n if n.endswith(".png") else f"build/shots/{n}.png"
    sheet.paste(Image.open(path).convert("RGB").resize((w, h)), ((i % 2) * w, (i // 2) * h))
sheet.save(sys.argv[1])
