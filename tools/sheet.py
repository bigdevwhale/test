"""Puts screenshots side by side: python tools/sheet.py a b c d -> build/_sheet.jpg"""
import sys
from PIL import Image
n = sys.argv[1:]; w, h = 960, 540; c = 2; o = Image.new("RGB", (w * c, h * ((len(n) + 1) // 2)))
for i, k in enumerate(n): o.paste(Image.open(f"build/{k}.jpg").resize((w, h), Image.LANCZOS), (i % c * w, i // c * h))
o.save("build/_sheet.jpg", quality=90)
