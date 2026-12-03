"""Siapkan aset logo Sanadiq POS dari design/sanadiq-logo.jpg.

Menghasilkan:
  app/mobile/assets/images/sanadiq_logo.png  -> logo lengkap (ikon + teks)
  app/mobile/assets/images/sanadiq_icon.png  -> ikon saja (untuk launcher icon)
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
SRC = ROOT / "design" / "sanadiq-logo.jpg"
OUT_DIR = ROOT / "app" / "mobile" / "assets" / "images"
OUT_DIR.mkdir(parents=True, exist_ok=True)

img = Image.open(SRC).convert("RGB")
w, h = img.size
print(f"sumber: {SRC.name} {w}x{h}")

# Cari baris yang mengandung konten (bukan putih polos).
gray = img.convert("L")
pixels = gray.load()
THRESHOLD = 245

row_has_content = []
for y in range(h):
    has = False
    for x in range(0, w, 2):
        if pixels[x, y] < THRESHOLD:
            has = True
            break
    row_has_content.append(has)

# Kelompokkan baris berisi konten menjadi blok (dipisah baris kosong).
blocks = []
start = None
for y, has in enumerate(row_has_content):
    if has and start is None:
        start = y
    elif not has and start is not None:
        if y - start > 8:  # abaikan noise
            blocks.append((start, y))
        start = None
if start is not None:
    blocks.append((start, h))

print("blok konten (y_awal, y_akhir):", blocks)

if not blocks:
    raise SystemExit("Tidak menemukan konten pada gambar.")

# Blok pertama = ikon.
icon_top, icon_bottom = blocks[0]

# Cari batas kiri/kanan ikon.
left, right = w, 0
for y in range(icon_top, icon_bottom):
    for x in range(w):
        if pixels[x, y] < THRESHOLD:
            left = min(left, x)
            right = max(right, x)

pad = 24
left = max(0, left - pad)
right = min(w, right + pad)
icon_top = max(0, icon_top - pad)
icon_bottom = min(h, icon_bottom + pad)

print(f"ikon bbox: x {left}..{right}, y {icon_top}..{icon_bottom}")

icon = img.crop((left, icon_top, right, icon_bottom))

# Jadikan persegi dengan latar putih.
side = max(icon.width, icon.height)
square = Image.new("RGB", (side, side), (255, 255, 255))
square.paste(icon, ((side - icon.width) // 2, (side - icon.height) // 2))
square = square.resize((1024, 1024), Image.LANCZOS)
square.save(OUT_DIR / "sanadiq_icon.png", "PNG", optimize=True)
print("✓ sanadiq_icon.png 1024x1024")

# Logo lengkap: potong margin putih berlebih, pertahankan rasio.
full = img.crop((0, max(0, blocks[0][0] - pad), w, min(h, blocks[-1][1] + pad)))
full.save(OUT_DIR / "sanadiq_logo.png", "PNG", optimize=True)
print(f"✓ sanadiq_logo.png {full.width}x{full.height}")
