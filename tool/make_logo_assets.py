"""Builds the splash/icon images from assets/logo.png.

Usage (from the project root, needs Pillow + numpy):
    python tool/make_logo_assets.py .
    dart run flutter_launcher_icons
    dart run flutter_native_splash:create
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

root = sys.argv[1]
src = Image.open(os.path.join(root, "assets", "logo.png")).convert("RGB")
a = np.asarray(src).astype(np.int32)
H, W = a.shape[:2]
os.makedirs(os.path.join(root, "assets", "images"), exist_ok=True)
os.makedirs(os.path.join(root, "assets", "icon"), exist_ok=True)

# ── 1. Badge with transparent background (flood fill from the corners) ──
dark = Image.fromarray(((a.max(axis=2) < 60) * 255).astype(np.uint8), "L").copy()  # copy: fromarray images can be read-only
for corner in [(0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)]:
    ImageDraw.floodfill(dark, corner, 128, thresh=0)
bg = np.asarray(dark) == 128
alpha = Image.fromarray(np.where(bg, 0, 255).astype(np.uint8), "L")
alpha = alpha.filter(ImageFilter.GaussianBlur(1.2))  # soften the cut edge
badge = src.convert("RGBA")
badge.putalpha(alpha)
x0, y0, x1, y1 = alpha.getbbox()
m = 10
badge = badge.crop((max(0, x0 - m), max(0, y0 - m), min(W, x1 + m), min(H, y1 + m)))
bw = 960
badge = badge.resize((bw, round(badge.height * bw / badge.width)), Image.LANCZOS)
badge.save(os.path.join(root, "assets", "images", "logo.png"), optimize=True)
print("badge", badge.size)

# ── 2. Badge-interior gradient: three colours measured inside the badge
# (top, middle, bottom), so no border glow sneaks in. ──
stops = np.array([[2, 22, 72], [0, 11, 55], [0, 6, 35]], dtype=np.float64)
col = np.stack(
    [np.interp(np.linspace(0, 2, 800), [0, 1, 2], stops[:, c]) for c in range(3)],
    axis=1,
)


def gradient(size):
    idx = np.linspace(0, len(col) - 1, size)
    rows = np.stack([np.interp(idx, np.arange(len(col)), col[:, c]) for c in range(3)], axis=1)
    img = np.repeat(rows[:, None, :], size, axis=1).astype(np.uint8)
    return Image.fromarray(img, "RGB")


# ── 3. Robot artwork with feathered edges so it blends into the gradient ──
robot = src.crop((390, 135, 1112, 618)).convert("RGBA")
rw, rh = robot.size
F = 75
yy, xx = np.mgrid[0:rh, 0:rw]
d = np.minimum.reduce([xx, rw - 1 - xx, yy, rh - 1 - yy]).astype(np.float64)
feather = np.clip(d / F, 0, 1)
feather = feather * feather * (3 - 2 * feather)  # smoothstep
robot.putalpha(Image.fromarray((feather * 255).astype(np.uint8), "L"))


def place(canvas, width_frac):
    cw, ch = canvas.size
    w = round(cw * width_frac)
    h = round(rh * w / rw)
    r = robot.resize((w, h), Image.LANCZOS)
    canvas.alpha_composite(r, ((cw - w) // 2, (ch - h) // 2))
    return canvas


# Full icon (iOS, web, older Android): gradient + robot filling most of it.
icon = place(gradient(1024).convert("RGBA"), 0.88)
icon.convert("RGB").save(os.path.join(root, "assets", "icon", "app_icon.png"), optimize=True)

# Adaptive icon (Android 8+): background + foreground kept in the safe zone.
gradient(1024).save(os.path.join(root, "assets", "icon", "app_icon_background.png"), optimize=True)
# flutter_launcher_icons adds a 16% inset around the foreground, so the
# robot fills most of this image and still lands inside the safe zone.
fg = place(Image.new("RGBA", (1024, 1024), (0, 0, 0, 0)), 0.86)
fg.save(os.path.join(root, "assets", "icon", "app_icon_foreground.png"), optimize=True)

# Android 12+ launch screen icon: content must fit a 768px circle in 1152px.
s12 = place(Image.new("RGBA", (1152, 1152), (0, 0, 0, 0)), 0.48)
s12.save(os.path.join(root, "assets", "icon", "splash_android12.png"), optimize=True)

mid = tuple(int(v) for v in col[len(col) // 2])
print("gradient mid colour #%02X%02X%02X" % mid)

# Small logo for the PDF report header (keeps the PDF file light).
small = badge.resize((240, round(badge.height * 240 / badge.width)), Image.LANCZOS)
small.save(os.path.join(root, "assets", "images", "logo_small.png"), optimize=True)
print("small logo", small.size)
