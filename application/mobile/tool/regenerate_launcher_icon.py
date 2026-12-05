"""Regenerasi aset launcher SNDQ dari master design/sndq-logo.png (memuat huruf S).

Master design/sndq-logo.png (700x700, RGBA transparan) berisi:
  - ikon (awning+toko+signal) : y 296..391, x 289..410
  - wordmark "SNDQ"    (4 glyph) : y 410..468, x 249..452
  - tagline                     : y 474..499  (dibuang — terlalu kecil utk ikon)

Menghasilkan aset sumber launcher (dipakai flutter_launcher_icons):
  assets/images/sndq_icon.png  (1024, RGB, latar putih)  — legacy/mipmap & PWA
  assets/images/sndq_fg.png    (1024, RGBA, transparan)  — adaptive foreground
"""
from pathlib import Path

from PIL import Image

ROOT = Path("/mnt/d/projects/event/saas/application/mobile")
SRC = ROOT.parent.parent / "design" / "sndq-logo.png"
OUT = ROOT / "assets" / "images"

src = Image.open(SRC).convert("RGBA")

# ---- temukan bbox konten gabungan (ikon + wordmark, tanpa tagline) ----
# memakai region y 286..475 (ikon sampe sebelum tagline utuh), x 235..482
ALPHA = 60
px = src.load()
w, h = src.size

# batas baris target: dari atas ikon (296) ke bawah wordmark (468), beri margin
y0, y1 = 288, 470
xs = [x for x in range(220, 500) if any(px[x, y][3] > ALPHA for y in range(y0, y1))]
ys = [y for y in range(288, 472) if any(px[x, y][3] > ALPHA for x in range(220, 500))]
left, right = min(xs), max(xs)
top, bottom = min(ys), max(ys)
print(f"bbox gabungan icon+wordmark: x {left}..{right} (w {right-left}), y {top}..{bottom} (h {bottom-top})")

# crop logo (ikon + SNDQ)
logo = src.crop((left, top, right + 1, bottom + 1))
lw, lh = logo.size
print(f"logo crop: {lw}x{lh}")

def place_on(canvas_size: int, scale_w: int, bg=(255, 255, 255, 255)):
    """Letakkan logo ter-scale (lebar scale_w) di tengah kanvas persegi."""
    canvas = Image.new("RGBA", (canvas_size, canvas_size), bg)
    ratio = scale_w / lw
    tw, th = int(round(lw * ratio)), int(round(lh * ratio))
    resized = logo.resize((tw, th), Image.LANCZOS)
    x = (canvas_size - tw) // 2
    y = (canvas_size - th) // 2
    canvas.alpha_composite(resized, (x, y))
    return canvas

# ---- sndq_icon.png : latar putih, logo lebar ~60% (614px) ----
icon = place_on(1024, 560)
icon.convert("RGB").save(OUT / "sndq_icon.png", "PNG", optimize=True)
print("OK sndq_icon.png")

# ---- sndq_fg.png : transparan, logo lebar ~55% (safety adaptive ~66%) ----
fg = place_on(1024, 540, bg=(0, 0, 0, 0))
fg.save(OUT / "sndq_fg.png", "PNG", optimize=True)
print("OK sndq_fg.png")