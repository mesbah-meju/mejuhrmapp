"""
Perfylo brand asset generator.

Single source of truth: tool/perfylo_icon_source.jpg (the approved Perfylo icon).

The approved artwork is a flat two-colour mark.  The JPEG is un-mixed into two
coverage masks (bottle green + accent green), up-sampled and re-thresholded so
edges stay crisp at any size.  Geometry, colours, negative space and rounded
corners of the approved icon are preserved - nothing is redrawn, rotated,
stretched or gradient-filled.

Usage (from the project root):
    python tool/generate_brand_assets.py

Requires: pillow, numpy, scipy.
"""
from __future__ import annotations

import json
import math
import os
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage, optimize

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "tool" / "perfylo_icon_source.jpg"
FONT_PATH = ROOT / "assets" / "fonts" / "Poppins-SemiBold.ttf"

# Colours sampled from the approved icon (median of the flat regions).
PRIMARY = (2, 100, 54)      # #026436  bottle green
ACCENT = (81, 184, 41)      # #51B829  secondary green
WHITE = (255, 255, 255)
DARK_BG = (35, 35, 35)      # #232323  app dark scaffold

SS = 8  # mask up-sampling factor


# --------------------------------------------------------------------------- #
# Mask extraction
# --------------------------------------------------------------------------- #
def load_masks():
    im = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float64)
    w = np.array(WHITE, dtype=np.float64)
    m = np.stack([np.array(PRIMARY) - w, np.array(ACCENT) - w], axis=1)  # 3x2
    pinv = np.linalg.pinv(m)                                            # 2x3
    coef = (im - w) @ pinv.T                                             # HxWx2
    coef = np.clip(coef, 0.0, 1.0)

    cover = coef.sum(axis=2)
    ys, xs = np.where(cover > 0.35)
    pad = 12
    y0, y1 = max(ys.min() - pad, 0), min(ys.max() + pad + 1, im.shape[0])
    x0, x1 = max(xs.min() - pad, 0), min(xs.max() + pad + 1, im.shape[1])
    coef = coef[y0:y1, x0:x1]

    # The JPEG carries compression noise on every edge.  Trace each colour layer
    # with potrace (smooth Bezier outlines, corners preserved) and re-rasterise
    # the vector outline, so edges are clean at every size.
    import potrace

    TS = 4                       # tracing resolution (px per source px)
    R = SS // TS                 # hi-res px per tracing px
    masks, paths = [], []
    for i in range(2):
        up = ndimage.zoom(coef[..., i], TS, order=3)
        up = ndimage.gaussian_filter(up, sigma=TS * 1.1)
        bm = potrace.Bitmap(~(up > 0.5))  # potracer treats False pixels as ink
        plist = bm.trace(turdsize=40, alphamax=1.15, opticurve=True,
                         opttolerance=1.2)
        polys, svg_cmds = [], []
        for curve in plist:
            pts = [(curve.start_point.x, curve.start_point.y)]
            cur = pts[0]
            cmd = [("M", cur)]
            for seg in curve.segments:
                end = (seg.end_point.x, seg.end_point.y)
                if seg.is_corner:
                    pts.append((seg.c.x, seg.c.y))
                    pts.append(end)
                    cmd.append(("L", (seg.c.x, seg.c.y)))
                    cmd.append(("L", end))
                else:
                    c1 = (seg.c1.x, seg.c1.y)
                    c2 = (seg.c2.x, seg.c2.y)
                    cmd.append(("C", c1, c2, end))
                    for t in np.linspace(0, 1, 33)[1:]:
                        u = 1 - t
                        pts.append((
                            u**3 * cur[0] + 3 * u * u * t * c1[0] + 3 * u * t * t * c2[0] + t**3 * end[0],
                            u**3 * cur[1] + 3 * u * u * t * c1[1] + 3 * u * t * t * c2[1] + t**3 * end[1]))
                cur = end
            polys.append(pts)
            svg_cmds.append(cmd)
        paths.append((up.shape, svg_cmds))
        # even-odd fill so holes (negative space) stay open
        h, w = up.shape
        acc = np.zeros((h * R, w * R), dtype=np.uint8)
        for pts in polys:
            layer = Image.new("1", (w * R, h * R), 0)
            ImageDraw.Draw(layer).polygon([(x * R, y * R) for x, y in pts], fill=1)
            acc ^= np.asarray(layer, dtype=np.uint8)
        masks.append(acc.astype(np.float32))
    primary, accent = masks
    global TRACED_PATHS, TRACE_SCALE
    TRACED_PATHS, TRACE_SCALE = paths, R

    # Tight crop to the symbol.
    union = np.maximum(primary, accent)
    ys, xs = np.where(union > 0.5)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    global CROP_ORIGIN
    CROP_ORIGIN = (x0, y0)
    return primary[y0:y1, x0:x1], accent[y0:y1, x0:x1]


TRACED_PATHS = []
TRACE_SCALE = 1
CROP_ORIGIN = (0, 0)
PRIMARY_MASK, ACCENT_MASK = load_masks()
SYM_H, SYM_W = PRIMARY_MASK.shape
ASPECT = SYM_W / SYM_H  # width / height of the symbol


def enclosing_circle():
    """Centre (cx, cy) and radius of the smallest circle containing the symbol,
    in hi-res mask pixels."""
    union = np.maximum(PRIMARY_MASK, ACCENT_MASK) > 0.5
    edge = union & ~ndimage.binary_erosion(union)
    ys, xs = np.where(edge)
    step = max(len(xs) // 4000, 1)
    pts = np.stack([xs[::step], ys[::step]], axis=1).astype(np.float64)

    def far(c):
        return np.max(np.hypot(pts[:, 0] - c[0], pts[:, 1] - c[1]))

    res = optimize.minimize(far, [SYM_W / 2, SYM_H / 2], method="Nelder-Mead",
                            options={"xatol": 0.1, "fatol": 0.1})
    return res.x[0], res.x[1], far(res.x)


CIRCLE = enclosing_circle()  # (cx, cy, r) in hi-res px


# --------------------------------------------------------------------------- #
# Rendering helpers
# --------------------------------------------------------------------------- #
def _resize_mask(mask: np.ndarray, size: tuple[int, int]) -> np.ndarray:
    img = Image.fromarray(mask, mode="F")
    down = size[0] < img.width and size[1] < img.height
    img = img.resize(size, Image.BOX if down else Image.LANCZOS)
    return np.clip(np.asarray(img), 0.0, 1.0)


def symbol(height: float, primary_rgb=PRIMARY, accent_rgb=ACCENT,
           width: float | None = None) -> Image.Image:
    """Tight-cropped RGBA symbol of the given pixel height (aspect preserved)."""
    h = max(int(round(height)), 1)
    w = max(int(round(h * ASPECT)), 1) if width is None else int(round(width))
    mp = _resize_mask(PRIMARY_MASK, (w, h))
    ma = _resize_mask(ACCENT_MASK, (w, h))
    alpha = np.clip(mp + ma, 0, 1)
    safe = np.where(alpha > 1e-6, alpha, 1.0)
    rgb = np.zeros((h, w, 3), dtype=np.float32)
    for c in range(3):
        rgb[..., c] = (mp * primary_rgb[c] + ma * accent_rgb[c]) / safe
    out = np.dstack([np.clip(rgb, 0, 255), alpha * 255.0]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def place_by_circle(canvas: Image.Image, radius_px: float, **colors):
    """Centre the symbol on the canvas so that its minimal enclosing circle has
    the requested radius (guarantees the mark survives any circular mask)."""
    cx, cy, r = CIRCLE
    scale = radius_px / r                      # hi-res px -> output px
    h = SYM_H * scale
    sym = symbol(h, **colors)
    sw, sh = sym.size
    ox = canvas.width / 2 - cx * scale
    oy = canvas.height / 2 - cy * scale
    canvas.alpha_composite(sym, (int(round(ox)), int(round(oy))))
    return canvas


def blank(size, bg=None):
    if isinstance(size, int):
        size = (size, size)
    return Image.new("RGBA", size, (0, 0, 0, 0) if bg is None else bg + (255,))


def save_png(img: Image.Image, path: Path, opaque=False, optimize_png=True):
    path.parent.mkdir(parents=True, exist_ok=True)
    if opaque:
        img = img.convert("RGB")
    img.save(path, "PNG", optimize=optimize_png)


def square_icon(size: int, pad_ratio: float = 0.025, **colors) -> Image.Image:
    """Square transparent canvas, symbol fitted by height with a small margin."""
    canvas = blank(size)
    h = size * (1 - 2 * pad_ratio)
    sym = symbol(h, **colors)
    canvas.alpha_composite(sym, ((size - sym.width) // 2, (size - sym.height) // 2))
    return canvas


MONO_WHITE = dict(primary_rgb=WHITE, accent_rgb=WHITE)
MONO_GREEN = dict(primary_rgb=PRIMARY, accent_rgb=PRIMARY)
DARK_MODE = dict(primary_rgb=WHITE, accent_rgb=ACCENT)


# --------------------------------------------------------------------------- #
# Wordmark + lockups
# --------------------------------------------------------------------------- #
WORD = "perfylo"
TRACKING = -0.012  # em


def _glyph_metrics(font):
    asc_top = font.getbbox("l")[1]       # top of 'l' (ascender)
    baseline = font.getbbox("x")[3]      # bottom of 'x' sits on baseline
    return asc_top, baseline


def wordmark(ascender_px: float, color) -> tuple[Image.Image, float, float]:
    """Render the wordmark so the 'l' ascender is `ascender_px` tall.
    Returns (image, ascender_top_y, baseline_y) with y relative to the image."""
    ref = ImageFont.truetype(str(FONT_PATH), 1000)
    a_top, base = _glyph_metrics(ref)
    size = 1000 * ascender_px / (base - a_top)
    font = ImageFont.truetype(str(FONT_PATH), int(round(size)))
    a_top, base = _glyph_metrics(font)

    pad = int(size * 0.25)
    widths = [font.getlength(ch) for ch in WORD]
    total = sum(widths) + TRACKING * size * (len(WORD) - 1)
    img = Image.new("RGBA", (int(total) + pad * 2, int(size * 1.6)), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    x = pad
    for ch, wch in zip(WORD, widths):
        d.text((x, pad), ch, font=font, fill=color + (255,))
        x += wch + TRACKING * size
    bbox = img.getbbox()
    top_off = bbox[1]
    img = img.crop(bbox)
    return img, a_top + pad - top_off, base + pad - top_off


def wordmark_tight(ascender_px: float, color) -> Image.Image:
    img, _, _ = wordmark(ascender_px, color)
    return img


def horizontal_lockup(icon_h: int, asc_ratio: float, gap_ratio: float,
                      icon_colors: dict, word_color) -> Image.Image:
    sym = symbol(icon_h, **icon_colors)
    wm, a_top, base = wordmark(icon_h * asc_ratio, word_color)
    gap = int(round(icon_h * gap_ratio))
    # centre the ascender..baseline band on the icon's vertical centre
    band_c = (a_top + base) / 2
    wm_y = int(round(icon_h / 2 - band_c))
    top = min(0, wm_y)
    bottom = max(icon_h, wm_y + wm.height)
    W = sym.width + gap + wm.width
    H = bottom - top
    canvas = blank((W, H))
    canvas.alpha_composite(sym, (0, -top))
    canvas.alpha_composite(wm, (sym.width + gap, wm_y - top))
    return canvas.crop(canvas.getbbox())


def vertical_lockup(icon_h: int, asc_ratio: float, gap_ratio: float,
                    icon_colors: dict, word_color) -> Image.Image:
    sym = symbol(icon_h, **icon_colors)
    wm = wordmark_tight(icon_h * asc_ratio, word_color)
    gap = int(round(icon_h * gap_ratio))
    W = max(sym.width, wm.width)
    H = sym.height + gap + wm.height
    canvas = blank((W, H))
    canvas.alpha_composite(sym, ((W - sym.width) // 2, 0))
    canvas.alpha_composite(wm, ((W - wm.width) // 2, sym.height + gap))
    return canvas


# --------------------------------------------------------------------------- #
# Output
# --------------------------------------------------------------------------- #
ASSETS = ROOT / "assets" / "branding"
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"
IOS_ICONSET = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
IOS_LAUNCH = ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset"
IOS_ASSETS = ROOT / "ios" / "Runner" / "Assets.xcassets"
WEB = ROOT / "web"
WINDOWS_RES = ROOT / "windows" / "runner" / "resources"

DENSITIES = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}

manifest: dict[str, dict] = {}


def record(path: Path, img: Image.Image):
    manifest[str(path.relative_to(ROOT)).replace("\\", "/")] = {
        "size": list(img.size)}


def out(img, path, opaque=False):
    save_png(img, path, opaque=opaque)
    record(path, img)


def gen_standalone_icons():
    d = ASSETS / "icons"
    out(square_icon(1024), d / "perfylo_icon.png")                       # full colour, transparent
    out(square_icon(1024, **DARK_MODE), d / "perfylo_icon_dark.png")      # dark-mode variant
    out(square_icon(1024, **MONO_WHITE), d / "perfylo_icon_white.png")    # white monochrome
    out(square_icon(1024, **MONO_GREEN), d / "perfylo_icon_green.png")    # bottle-green monochrome
    original = blank(1024, WHITE)
    original.alpha_composite(square_icon(1024))
    out(original, d / "perfylo_icon_original.png", opaque=True)           # on white, as approved
    write_svg(d / "perfylo_icon.svg", "#%02X%02X%02X" % PRIMARY, "#%02X%02X%02X" % ACCENT)


def write_svg(path: Path, primary_hex: str, accent_hex: str):
    """Vector version of the traced symbol (design hand-off / documentation)."""
    x0, y0 = CROP_ORIGIN
    ox, oy = x0 / TRACE_SCALE, y0 / TRACE_SCALE
    w, h = SYM_W / TRACE_SCALE, SYM_H / TRACE_SCALE

    def fmt(p):
        return f"{p[0] - ox:.2f} {p[1] - oy:.2f}"

    parts = []
    for (shape, cmds), colour in zip(TRACED_PATHS, (primary_hex, accent_hex)):
        d = []
        for cmd in cmds:
            for c in cmd:
                if c[0] == "C":
                    d.append("C" + " ".join(fmt(p) for p in c[1:]))
                else:
                    d.append(c[0] + fmt(c[1]))
            d.append("Z")
        joined = "".join(d)
        parts.append(f'<path fill="{colour}" fill-rule="evenodd" d="{joined}"/>')
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w:.2f} {h:.2f}" '
           f'role="img" aria-label="Perfylo">' + "".join(parts) + "</svg>")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(svg, encoding="utf-8")


def gen_lockups():
    d = ASSETS / "logos"
    variants = {
        "": (dict(), PRIMARY),
        "_dark": (DARK_MODE, WHITE),
        "_white": (MONO_WHITE, WHITE),
    }
    for suffix, (icon_colors, word_color) in variants.items():
        out(horizontal_lockup(512, 0.40, 0.30, icon_colors, word_color),
            d / f"perfylo_logo_horizontal{suffix}.png")
        out(horizontal_lockup(512, 0.50, 0.20, icon_colors, word_color),
            d / f"perfylo_logo_compact{suffix}.png")
        out(vertical_lockup(512, 0.26, 0.22, icon_colors, word_color),
            d / f"perfylo_logo_vertical{suffix}.png")
    out(wordmark_tight(256, PRIMARY), d / "perfylo_wordmark.png")
    out(wordmark_tight(256, WHITE), d / "perfylo_wordmark_white.png")


def gen_android():
    # --- adaptive foreground + monochrome (108dp canvas, 66dp safe circle) ---
    for name, scale in DENSITIES.items():
        px = int(round(108 * scale))
        r = 33 * scale
        fg = place_by_circle(blank(px), r)
        out(fg, ANDROID_RES / f"mipmap-{name}" / "ic_launcher_foreground.png")
        mono = place_by_circle(blank(px), r, **MONO_WHITE)
        out(mono, ANDROID_RES / f"mipmap-{name}" / "ic_launcher_monochrome.png")

        # --- legacy launcher (API < 26): 48dp, no OS mask, so full-bleed square ---
        lpx = int(round(48 * scale))
        legacy = place_by_circle(blank(lpx, WHITE), 0.37 * lpx)
        out(legacy, ANDROID_RES / f"mipmap-{name}" / "ic_launcher.png", opaque=True)

        # --- notification small icon (24dp, white silhouette) ---
        npx = int(round(24 * scale))
        nh = npx * 0.92
        sym = symbol(nh, **MONO_WHITE)
        n = blank(npx)
        n.alpha_composite(sym, ((npx - sym.width) // 2, (npx - sym.height) // 2))
        out(n, ANDROID_RES / f"drawable-{name}" / "ic_stat_perfylo.png")

        # --- Android 12+ / legacy splash icon (288dp canvas, 192dp circle) ---
        spx = int(round(288 * scale))
        r_s = 90 * scale
        out(place_by_circle(blank(spx), r_s),
            ANDROID_RES / f"drawable-{name}" / "splash_icon.png")
        out(place_by_circle(blank(spx), r_s, **DARK_MODE),
            ANDROID_RES / f"drawable-night-{name}" / "splash_icon.png")


def gen_store_and_master():
    d = ASSETS / "store"
    master = place_by_circle(blank(1024, WHITE), 0.35 * 1024)
    out(master, d / "perfylo_app_icon_1024.png", opaque=True)
    play = place_by_circle(blank(512, WHITE), 0.35 * 512)
    out(play, d / "perfylo_play_store_512.png", opaque=True)
    # splash artwork used by Flutter in-app splash/loading is the vertical logo.


IOS_SIZES = [  # (filename, pixels)
    ("Icon-App-20x20@1x.png", 20), ("Icon-App-20x20@2x.png", 40), ("Icon-App-20x20@3x.png", 60),
    ("Icon-App-29x29@1x.png", 29), ("Icon-App-29x29@2x.png", 58), ("Icon-App-29x29@3x.png", 87),
    ("Icon-App-40x40@1x.png", 40), ("Icon-App-40x40@2x.png", 80), ("Icon-App-40x40@3x.png", 120),
    ("Icon-App-60x60@2x.png", 120), ("Icon-App-60x60@3x.png", 180),
    ("Icon-App-76x76@1x.png", 76), ("Icon-App-76x76@2x.png", 152),
    ("Icon-App-83.5x83.5@2x.png", 167), ("Icon-App-1024x1024@1x.png", 1024),
]


def gen_ios():
    for fname, px in IOS_SIZES:
        img = place_by_circle(blank(px, WHITE), 0.35 * px)
        out(img, IOS_ICONSET / fname, opaque=True)   # iOS icons must not have alpha

    # Launch image: brand icon only, 128pt square, light + dark appearances.
    for scale in (1, 2, 3):
        px = 128 * scale
        suffix = "" if scale == 1 else f"@{scale}x"
        out(square_icon(px, pad_ratio=0.0), IOS_LAUNCH / f"LaunchImage{suffix}.png")
        out(square_icon(px, pad_ratio=0.0, **DARK_MODE), IOS_LAUNCH / f"LaunchImageDark{suffix}.png")


def gen_web_windows():
    for name, px, radius in (("Icon-192.png", 192, 0.40), ("Icon-512.png", 512, 0.40),
                             ("Icon-maskable-192.png", 192, 0.33), ("Icon-maskable-512.png", 512, 0.33)):
        out(place_by_circle(blank(px, WHITE), radius * px), WEB / "icons" / name, opaque=True)
    out(square_icon(32, pad_ratio=0.04), WEB / "favicon.png")

    ico_sizes = [16, 24, 32, 48, 64, 128, 256]
    icons = [square_icon(s, pad_ratio=0.04) for s in ico_sizes]
    WINDOWS_RES.mkdir(parents=True, exist_ok=True)
    icons[-1].save(WINDOWS_RES / "app_icon.ico", format="ICO",
                   sizes=[(s, s) for s in ico_sizes])


def main():
    print(f"symbol {SYM_W}x{SYM_H} (hi-res), aspect {ASPECT:.4f}, "
          f"enclosing circle r={CIRCLE[2]:.0f} @({CIRCLE[0]:.0f},{CIRCLE[1]:.0f})")
    gen_standalone_icons()
    gen_lockups()
    gen_store_and_master()
    gen_android()
    gen_ios()
    gen_web_windows()
    (ROOT / "tool" / "brand_asset_manifest.json").write_text(
        json.dumps({"primary": "#%02X%02X%02X" % PRIMARY,
                    "accent": "#%02X%02X%02X" % ACCENT,
                    "symbol_aspect_w_over_h": round(ASPECT, 5),
                    "assets": manifest}, indent=2))
    print(f"generated {len(manifest)} raster assets")


if __name__ == "__main__":
    main()
