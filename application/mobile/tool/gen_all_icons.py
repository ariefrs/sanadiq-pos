"""Generate seluruh ikon Sanadiq POS dari favicon Pexita.

Sumber tunggal: ~/projects/event/pexita.org/uploads/company/favicon.png (48x48, latar putih).
Menghasilkan:
  - web/favicon.png + web/icons/*  (PWA)
  - assets/images/sanadiq_icon.png (1024, sumber launcher/in-app)
  - assets/images/sanadiq_logo.png (512, logo mark)
  - android mipmap ic_launcher.png  (legacy, 5 densitas)
  - android drawable ic_launcher_foreground.png (adaptive, 5 densitas)
  - ios AppIcon.appiconset/*.png (26 ukuran)
"""
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path("/home/ariefrs/projects/event/saas/application")
MOBILE = ROOT / "mobile"
SRC = Path("/home/ariefrs/projects/event/pexita.org/uploads/company/favicon.png")

# Flatten favicon ke latar putih solid (buang transparansi tepi).
src_rgba = Image.open(SRC).convert("RGBA")
white_bg = Image.new("RGBA", src_rgba.size, (255, 255, 255, 255))
FLAT = Image.alpha_composite(white_bg, src_rgba).convert("RGB")


def resize(size: int) -> Image.Image:
    img = FLAT.resize((size, size), Image.LANCZOS)
    return img.filter(ImageFilter.UnsharpMask(radius=1.2, percent=60, threshold=2))


def mark_on_white(size: int, content_frac: float) -> Image.Image:
    """Ikon mark di tengah kanvas putih, mark = content_frac * size."""
    canvas = Image.new("RGB", (size, size), (255, 255, 255))
    inner = max(1, int(size * content_frac))
    canvas.paste(resize(inner), ((size - inner) // 2, (size - inner) // 2))
    return canvas


# ---- 1. WEB / PWA ----
web_dir = MOBILE / "web"
icons_dir = web_dir / "icons"
icons_dir.mkdir(parents=True, exist_ok=True)
Image.open(SRC).convert("RGBA").save(web_dir / "favicon.png", "PNG", optimize=True)
for s in (192, 512):
    resize(s).save(icons_dir / f"Icon-{s}.png", "PNG", optimize=True)
    mark_on_white(s, 0.8).save(icons_dir / f"Icon-maskable-{s}.png", "PNG", optimize=True)

# ---- 2. ASET IN-APP ----
assets = MOBILE / "assets" / "images"
assets.mkdir(parents=True, exist_ok=True)
resize(1024).save(assets / "sanadiq_icon.png", "PNG", optimize=True)
resize(512).save(assets / "sanadiq_logo.png", "PNG", optimize=True)

# ---- 3. ANDROID ----
res = MOBILE / "android" / "app" / "src" / "main" / "res"
# Legacy mipmap (persegi penuh).
mipmap = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
for dpi, size in mipmap.items():
    d = res / f"mipmap-{dpi}"
    d.mkdir(parents=True, exist_ok=True)
    resize(size).save(d / "ic_launcher.png", "PNG", optimize=True)
# Adaptive foreground (108dp basis; mark 60% agar aman dari mask & inset 16%).
fg = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}
for dpi, size in fg.items():
    d = res / f"drawable-{dpi}"
    d.mkdir(parents=True, exist_ok=True)
    mark_on_white(size, 0.60).save(d / "ic_launcher_foreground.png", "PNG", optimize=True)

# ---- 4. IOS ----
ios_dir = MOBILE / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
ios_sizes = {
    "Icon-App-20x20@1x.png": 20, "Icon-App-20x20@2x.png": 40, "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29, "Icon-App-29x29@2x.png": 58, "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40, "Icon-App-40x40@2x.png": 80, "Icon-App-40x40@3x.png": 120,
    "Icon-App-50x50@1x.png": 50, "Icon-App-50x50@2x.png": 100,
    "Icon-App-57x57@1x.png": 57, "Icon-App-57x57@2x.png": 114,
    "Icon-App-60x60@2x.png": 120, "Icon-App-60x60@3x.png": 180,
    "Icon-App-72x72@1x.png": 72, "Icon-App-72x72@2x.png": 144,
    "Icon-App-76x76@1x.png": 76, "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}
for fname, size in ios_sizes.items():
    resize(size).save(ios_dir / fname, "PNG", optimize=True)

print("Generated:")
print("  web/favicon.png + web/icons/Icon-{192,512, maskable-192, maskable-512}.png")
print("  assets/images/sanadiq_icon.png (1024), sanadiq_logo.png (512)")
print("  android mipmap ic_launcher (5) + drawable ic_launcher_foreground (5)")
print(f"  ios AppIcon ({len(ios_sizes)} files)")