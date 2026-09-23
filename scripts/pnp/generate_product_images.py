"""Generate the branded product imagery for the Plug & Play catalog.

Every Product2 in the PNP-* catalog gets an 800x800 tile drawn with the palette
sampled from the Plug & Play logo (cyan #02F4E4, blue #30A2CD, navy #1D2A57).
Following the qb-product-images pattern, each tile is emitted as a StaticResource
under unpackaged/post_pnp_ux/staticresources/ and Product2.DisplayUrl is pointed
at /resource/<name>, which keeps the datasets portable across orgs.

The script owns three artifacts, all regenerated from the PRODUCTS table below:
  * unpackaged/post_pnp_ux/staticresources/PnP_<SKU>.png (+ .resource-meta.xml)
  * datasets/sfdmu/pnp/en-US/pnp-product-images/Product2.csv
  * the DisplayUrl column of datasets/sfdmu/pnp/en-US/pnp-pcm/Product2.csv

Usage:
    python scripts/pnp/generate_product_images.py [--sheet PATH]
"""

from __future__ import annotations

import argparse
import csv
import math
from pathlib import Path
from xml.sax.saxutils import escape

from PIL import Image, ImageDraw, ImageFont

# Palette sampled from LOGO PLUS AND PLAY REDUCIDO.webp
CYAN = (2, 244, 228)
TEAL = (23, 208, 218)
BLUE = (48, 162, 205)
NAVY = (29, 42, 87)
NAVY_DEEP = (14, 21, 62)
WHITE = (255, 255, 255)

SIZE = 800
SS = 3  # supersampling factor; the tile is drawn at SIZE*SS then downscaled

FONT_FILE = "/System/Library/Fonts/HelveticaNeue.ttc"
FONT_BOLD = 1
FONT_BLACK_CONDENSED = 9
FONT_MEDIUM = 10

STATIC_RESOURCE_DIR = Path("unpackaged/post_pnp_ux/staticresources")
IMAGE_DATASET_CSV = Path("datasets/sfdmu/pnp/en-US/pnp-product-images/Product2.csv")
PCM_DATASET_CSV = Path("datasets/sfdmu/pnp/en-US/pnp-pcm/Product2.csv")

RESOURCE_META = """<?xml version="1.0" encoding="UTF-8"?>
<StaticResource xmlns="http://soap.sforce.com/2006/04/metadata">
    <cacheControl>Public</cacheControl>
    <contentType>image/png</contentType>
    <description>{description}</description>
</StaticResource>
"""

# Icon box in design coordinates: the area every icon is drawn into.
ICON_BOX = (250, 185, 550, 485)


def font(index: int, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_FILE, size * SS, index=index)


class Tile:
    """An 800x800 drawing surface with design-space coordinate helpers."""

    def __init__(self) -> None:
        self.img = Image.new("RGB", (SIZE * SS, SIZE * SS), NAVY_DEEP)
        self.d = ImageDraw.Draw(self.img, "RGBA")

    # -- coordinate helpers -------------------------------------------------
    @staticmethod
    def pts(seq):
        return [(x * SS, y * SS) for x, y in seq]

    @staticmethod
    def box(x0, y0, x1, y1):
        return [x0 * SS, y0 * SS, x1 * SS, y1 * SS]

    # -- primitives ---------------------------------------------------------
    def stroke(self, seq, color, width, closed=False, caps=True):
        seq = list(seq) + ([seq[0]] if closed else [])
        self.d.line(self.pts(seq), fill=color, width=int(width * SS), joint="curve")
        if caps and not closed:
            r = width * SS / 2
            for x, y in self.pts([seq[0], seq[-1]]):
                self.d.ellipse([x - r, y - r, x + r, y + r], fill=color)

    def polygon(self, seq, fill=None, outline=None, width=0):
        if fill:
            self.d.polygon(self.pts(seq), fill=fill)
        if outline:
            self.stroke(seq, outline, width, closed=True)

    def circle(self, cx, cy, r, fill=None, outline=None, width=0):
        self.d.ellipse(
            self.box(cx - r, cy - r, cx + r, cy + r),
            fill=fill,
            outline=outline,
            width=int(width * SS) if width else 0,
        )

    def rrect(self, x0, y0, x1, y1, radius, fill=None, outline=None, width=0):
        self.d.rounded_rectangle(
            self.box(x0, y0, x1, y1),
            radius=radius * SS,
            fill=fill,
            outline=outline,
            width=int(width * SS) if width else 0,
        )

    def arc(self, cx, cy, r, start, end, color, width):
        self.d.arc(
            self.box(cx - r, cy - r, cx + r, cy + r),
            start,
            end,
            fill=color,
            width=int(width * SS),
        )

    def text(self, x, y, s, fnt, color, anchor="mm", spacing=0):
        if spacing:
            widths = [self.d.textlength(ch, font=fnt) + spacing * SS for ch in s]
            total = sum(widths) - spacing * SS
            cursor = x * SS - (total / 2 if anchor[0] == "m" else 0)
            for ch, w in zip(s, widths):
                self.d.text((cursor, y * SS), ch, font=fnt, fill=color, anchor="l" + anchor[1])
                cursor += w
            return
        self.d.text((x * SS, y * SS), s, font=fnt, fill=color, anchor=anchor)

    def finish(self) -> Image.Image:
        return self.img.resize((SIZE, SIZE), Image.LANCZOS)


# ---------------------------------------------------------------------------
# Shape helpers
# ---------------------------------------------------------------------------
def star_points(cx, cy, outer, inner, count=5, rotation=-90):
    pts = []
    for i in range(count * 2):
        r = outer if i % 2 == 0 else inner
        a = math.radians(rotation + i * 180 / count)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def gear_points(cx, cy, outer, inner, teeth=10):
    pts = []
    step = 360 / (teeth * 2)
    for i in range(teeth * 2):
        r = outer if i % 2 == 0 else inner
        a0 = math.radians(i * step)
        a1 = math.radians((i + 1) * step - step * 0.15)
        pts.append((cx + r * math.cos(a0), cy + r * math.sin(a0)))
        pts.append((cx + r * math.cos(a1), cy + r * math.sin(a1)))
    return pts


def heart_points(cx, cy, size, steps=48):
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((cx + x * size / 32, cy + y * size / 32))
    return pts


def play_mark(t: Tile, x, y, size, triangle=CYAN, letter=WHITE, counter=NAVY_DEEP):
    """The Plug & Play logo mark: a rounded play chevron overlaid by a P."""
    tri = [(x + size * 0.02, y + size * 0.10), (x + size * 0.72, y + size * 0.42), (x + size * 0.02, y + size * 0.74)]
    t.polygon(tri, fill=triangle)
    t.stroke(tri, triangle, size * 0.18, closed=True)

    stem_w = size * 0.22
    sx = x + size * 0.40
    bowl_r = size * 0.30
    bowl_cy = y + size * 0.26 + bowl_r
    t.circle(sx + stem_w * 0.45, bowl_cy, bowl_r, fill=letter)
    t.circle(sx + stem_w * 0.45, bowl_cy, bowl_r - stem_w, fill=counter)
    t.rrect(sx, y + size * 0.26, sx + stem_w, y + size * 1.0, stem_w / 2, fill=letter)


# ---------------------------------------------------------------------------
# Icons — each draws into ICON_BOX
# ---------------------------------------------------------------------------
def _n(u, v):
    x0, y0, x1, y1 = ICON_BOX
    return (x0 + u * (x1 - x0), y0 + v * (y1 - y0))


W = 14  # default stroke width


def icon_network(t: Tile):
    cx, cy = _n(0.5, 0.5)
    for i in range(6):
        a = math.radians(-90 + i * 60)
        px, py = cx + 108 * math.cos(a), cy + 108 * math.sin(a)
        t.stroke([(cx, cy), (px, py)], BLUE, 7)
    for i in range(6):
        a = math.radians(-90 + i * 60)
        px, py = cx + 108 * math.cos(a), cy + 108 * math.sin(a)
        if i % 2 == 0:
            t.circle(px, py, 24, fill=CYAN)
        else:
            t.circle(px, py, 24, fill=NAVY_DEEP, outline=WHITE, width=8)
    t.circle(cx, cy, 42, fill=NAVY_DEEP, outline=CYAN, width=W)
    t.circle(cx, cy, 16, fill=CYAN)


def icon_shield_star(t: Tile):
    shield = [
        _n(0.5, 0.02), _n(0.94, 0.20), _n(0.94, 0.52),
        _n(0.5, 0.98), _n(0.06, 0.52), _n(0.06, 0.20),
    ]
    t.polygon(shield, fill=(2, 244, 228, 26))
    t.stroke(shield, CYAN, W, closed=True)
    cx, cy = _n(0.5, 0.46)
    t.polygon(star_points(cx, cy, 62, 26), fill=WHITE)


def icon_placeholder_box(t: Tile):
    x0, y0 = _n(0.04, 0.12)
    x1, y1 = _n(0.96, 0.88)
    dash, gap = 26, 18
    x = x0
    while x < x1:
        t.stroke([(x, y0), (min(x + dash, x1), y0)], BLUE, 10)
        t.stroke([(x, y1), (min(x + dash, x1), y1)], BLUE, 10)
        x += dash + gap
    y = y0
    while y < y1:
        t.stroke([(x0, y), (x0, min(y + dash, y1))], BLUE, 10)
        t.stroke([(x1, y), (x1, min(y + dash, y1))], BLUE, 10)
        y += dash + gap
    for i, frac in enumerate((0.72, 0.52, 0.34)):
        yy = _n(0.5, 0.32 + i * 0.19)[1]
        t.stroke([(_n(0.5 - frac / 2, 0)[0], yy), (_n(0.5 + frac / 2, 0)[0], yy)], CYAN, W)


def icon_booth(t: Tile):
    t.rrect(*_n(0.06, 0.04), *_n(0.94, 0.16), 10, fill=CYAN)
    x0, y0 = _n(0.10, 0.16)
    x1, y1 = _n(0.90, 0.60)
    t.rrect(x0, y0, x1, y1, 12, fill=(2, 244, 228, 26), outline=CYAN, width=W)
    for i in range(3):
        yy = y0 + 40 + i * 42
        t.stroke([(x0 + 34, yy), (x1 - 34 - i * 56, yy)], BLUE, 12)
    t.rrect(*_n(0.16, 0.66), *_n(0.84, 0.84), 10, fill=BLUE)
    t.stroke([_n(0.24, 0.84), _n(0.24, 0.98)], WHITE, 12)
    t.stroke([_n(0.76, 0.84), _n(0.76, 0.98)], WHITE, 12)


def icon_funnel(t: Tile):
    funnel = [
        _n(0.02, 0.16), _n(0.98, 0.16), _n(0.60, 0.56),
        _n(0.60, 0.96), _n(0.40, 0.84), _n(0.40, 0.56),
    ]
    t.polygon(funnel, fill=(2, 244, 228, 30))
    t.stroke(funnel, CYAN, W, closed=True)
    for u in (0.24, 0.5, 0.76):
        t.circle(*_n(u, 0.02), 14, fill=BLUE)


def icon_book(t: Tile):
    left = [_n(0.5, 0.16), _n(0.04, 0.26), _n(0.04, 0.84), _n(0.5, 0.74)]
    right = [_n(0.5, 0.16), _n(0.96, 0.26), _n(0.96, 0.84), _n(0.5, 0.74)]
    for page in (left, right):
        t.polygon(page, fill=(2, 244, 228, 26))
        t.stroke(page, CYAN, W, closed=True)
    t.stroke([_n(0.5, 0.16), _n(0.5, 0.74)], WHITE, 12)
    for i in range(3):
        v = 0.38 + i * 0.14
        t.stroke([_n(0.12, v - 0.02), _n(0.40, v)], BLUE, 9)
        t.stroke([_n(0.60, v), _n(0.88, v - 0.02)], BLUE, 9)


def icon_chart_magnifier(t: Tile):
    base = _n(0.5, 0.92)[1]
    for i, h in enumerate((0.34, 0.56, 0.44)):
        x = _n(0.10 + i * 0.20, 0)[0]
        t.rrect(x, base - (base - _n(0.5, 0.08)[1]) * h, x + 46, base, 8, fill=BLUE if i != 1 else CYAN)
    t.stroke([_n(0.02, 0.92), _n(0.98, 0.92)], WHITE, 10)
    cx, cy = _n(0.70, 0.36)
    t.circle(cx, cy, 76, fill=(14, 21, 62, 200), outline=CYAN, width=W)
    t.stroke([(cx + 54, cy + 54), _n(0.98, 0.78)], CYAN, 18)


def icon_envelope(t: Tile):
    x0, y0 = _n(0.03, 0.20)
    x1, y1 = _n(0.97, 0.80)
    t.rrect(x0, y0, x1, y1, 16, fill=(2, 244, 228, 24), outline=CYAN, width=W)
    t.stroke([(x0 + 12, y0 + 16), ((x0 + x1) / 2, _n(0.5, 0.56)[1]), (x1 - 12, y0 + 16)], CYAN, W)
    t.circle(*_n(0.92, 0.16), 34, fill=NAVY_DEEP)
    t.circle(*_n(0.92, 0.16), 24, fill=CYAN)


def icon_palette(t: Tile):
    cx, cy = _n(0.44, 0.5)
    t.circle(cx, cy, 122, fill=(2, 244, 228, 24), outline=CYAN, width=W)
    t.circle(cx + 52, cy + 52, 30, fill=NAVY_DEEP)
    for (u, v), col in zip(
        ((0.30, 0.24), (0.16, 0.48), (0.30, 0.72), (0.58, 0.22)),
        (CYAN, WHITE, BLUE, TEAL),
    ):
        t.circle(*_n(u, v), 20, fill=col)
    t.stroke([_n(0.72, 0.86), _n(0.98, 0.20)], BLUE, 16)
    t.circle(*_n(0.98, 0.16), 18, fill=CYAN)


def icon_browser(t: Tile):
    x0, y0 = _n(0.02, 0.12)
    x1, y1 = _n(0.98, 0.88)
    t.rrect(x0, y0, x1, y1, 16, fill=(2, 244, 228, 20), outline=CYAN, width=W)
    t.stroke([(x0, y0 + 56), (x1, y0 + 56)], CYAN, 10)
    for i in range(3):
        t.circle(x0 + 34 + i * 34, y0 + 28, 10, fill=BLUE)
    t.rrect(x0 + 34, y0 + 92, x1 - 34, y0 + 176, 10, fill=CYAN)
    for i in range(2):
        t.stroke([(x0 + 34, y0 + 216 + i * 40), (x1 - 34 - i * 90, y0 + 216 + i * 40)], BLUE, 12)


def icon_megaphone(t: Tile):
    horn = [_n(0.04, 0.34), _n(0.56, 0.08), _n(0.56, 0.86), _n(0.04, 0.60)]
    t.polygon(horn, fill=(2, 244, 228, 30))
    t.stroke(horn, CYAN, W, closed=True)
    t.rrect(*_n(0.14, 0.60), *_n(0.28, 0.98), 8, fill=BLUE)
    cx, cy = _n(0.52, 0.47)
    for r, col in ((70, CYAN), (110, BLUE), (150, TEAL)):
        t.arc(cx, cy, r, -55, 55, col, 12)


def icon_bubbles(t: Tile):
    t.rrect(*_n(0.02, 0.08), *_n(0.70, 0.58), 24, fill=(2, 244, 228, 26), outline=CYAN, width=W)
    t.polygon([_n(0.18, 0.58), _n(0.36, 0.58), _n(0.20, 0.76)], fill=CYAN)
    t.polygon(heart_points(*_n(0.36, 0.32), 88), fill=WHITE)
    t.rrect(*_n(0.36, 0.52), *_n(0.98, 0.94), 22, fill=NAVY_DEEP, outline=BLUE, width=12)
    t.polygon([_n(0.80, 0.94), _n(0.94, 0.94), _n(0.90, 1.06)], fill=BLUE)
    for i in range(2):
        t.stroke([_n(0.46, 0.66 + i * 0.14), _n(0.88 - i * 0.16, 0.66 + i * 0.14)], BLUE, 11)


def icon_doc_chart(t: Tile):
    body = [_n(0.14, 0.02), _n(0.70, 0.02), _n(0.90, 0.22), _n(0.90, 0.98), _n(0.14, 0.98)]
    t.polygon(body, fill=(2, 244, 228, 22))
    t.stroke(body, CYAN, W, closed=True)
    t.stroke([_n(0.70, 0.02), _n(0.70, 0.22), _n(0.90, 0.22)], CYAN, 11)
    base = _n(0.5, 0.86)[1]
    for i, h in enumerate((0.24, 0.44, 0.34)):
        x = _n(0.26 + i * 0.17, 0)[0]
        t.rrect(x, base - h * 260, x + 36, base, 6, fill=CYAN if i == 1 else BLUE)
    t.stroke([_n(0.22, 0.86), _n(0.80, 0.86)], WHITE, 8)


def icon_video_play(t: Tile):
    x0, y0 = _n(0.02, 0.10)
    x1, y1 = _n(0.98, 0.78)
    t.rrect(x0, y0, x1, y1, 20, fill=(2, 244, 228, 22), outline=CYAN, width=W)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    tri = [(cx - 42, cy - 54), (cx + 62, cy), (cx - 42, cy + 54)]
    t.polygon(tri, fill=CYAN)
    t.stroke(tri, CYAN, 20, closed=True)
    t.stroke([_n(0.20, 0.92), _n(0.80, 0.92)], BLUE, 12)


def icon_clock(t: Tile):
    cx, cy = _n(0.5, 0.48)
    t.circle(cx, cy, 132, fill=(2, 244, 228, 22), outline=CYAN, width=W)
    for i in range(12):
        a = math.radians(i * 30)
        r0, r1 = 106, 118
        t.stroke(
            [(cx + r0 * math.cos(a), cy + r0 * math.sin(a)), (cx + r1 * math.cos(a), cy + r1 * math.sin(a))],
            BLUE,
            8,
        )
    t.stroke([(cx, cy), (cx, cy - 78)], WHITE, 14)
    t.stroke([(cx, cy), (cx - 66, cy + 40)], WHITE, 14)
    t.circle(cx, cy, 14, fill=CYAN)


def icon_easel(t: Tile):
    x0, y0 = _n(0.04, 0.02)
    x1, y1 = _n(0.96, 0.66)
    t.rrect(x0, y0, x1, y1, 14, fill=(2, 244, 228, 22), outline=CYAN, width=W)
    t.stroke([_n(0.18, 0.52), _n(0.38, 0.30), _n(0.58, 0.40), _n(0.84, 0.14)], CYAN, 16)
    t.stroke([_n(0.72, 0.14), _n(0.84, 0.14), _n(0.84, 0.26)], CYAN, 14)
    t.stroke([_n(0.5, 0.66), _n(0.5, 0.80)], BLUE, 12)
    t.stroke([_n(0.22, 0.98), _n(0.5, 0.80), _n(0.78, 0.98)], BLUE, 12)


def icon_calendar_star(t: Tile):
    x0, y0 = _n(0.04, 0.10)
    x1, y1 = _n(0.96, 0.94)
    t.stroke([_n(0.26, 0.00), _n(0.26, 0.20)], BLUE, 14)
    t.stroke([_n(0.74, 0.00), _n(0.74, 0.20)], BLUE, 14)
    t.rrect(x0, y0, x1, y1, 16, fill=(2, 244, 228, 22), outline=CYAN, width=W)
    t.rrect(x0 + 7, y0 + 7, x1 - 7, y0 + 62, 10, fill=CYAN)
    t.polygon(star_points(*_n(0.5, 0.60), 66, 28), fill=WHITE)


def icon_gear_blueprint(t: Tile):
    for i in range(4):
        v = 0.10 + i * 0.26
        t.stroke([_n(0.0, v), _n(1.0, v)], (48, 162, 205, 90), 5)
        t.stroke([_n(v, 0.0), _n(v, 1.0)], (48, 162, 205, 90), 5)
    cx, cy = _n(0.5, 0.5)
    gear = gear_points(cx, cy, 138, 106, teeth=9)
    t.polygon(gear, fill=(2, 244, 228, 34))
    t.stroke(gear, CYAN, 12, closed=True)
    t.circle(cx, cy, 56, fill=NAVY_DEEP, outline=CYAN, width=W)
    t.circle(cx, cy, 18, fill=CYAN)


# ---------------------------------------------------------------------------
# Catalog
# ---------------------------------------------------------------------------
PRODUCTS = [
    ("PNP-ECOSYSTEM", "Ecosystem", icon_network),
    ("PNP-ANCHOR", "Anchor", icon_shield_star),
    ("PNP-LARGE-CUSTOM", "Large Custom Membership", icon_placeholder_box),
    ("PNP-CPC", "Custom Program Creation", icon_gear_blueprint),
    ("PNP-SVC-EXPO", "Expo", icon_booth),
    ("PNP-SVC-DEALFLOW", "Dealflow", icon_funnel),
    ("PNP-SVC-PLAYBOOK", "Playbook Access", icon_book),
    ("PNP-SVC-RESEARCH", "General Market Research & Industry Analysis", icon_chart_magnifier),
    ("PNP-SVC-EMAIL", "Email Promotion & Support", icon_envelope),
    ("PNP-SVC-EVTDESIGN", "Event Design & Branding Materials", icon_palette),
    ("PNP-SVC-EVTPAGE", "Event Page Creation", icon_browser),
    ("PNP-SVC-PR", "Press Release & Media Distribution", icon_megaphone),
    ("PNP-SVC-SOCIAL", "Social Media Posts", icon_bubbles),
    ("PNP-SVC-REPORT", "Report Design Support", icon_doc_chart),
    ("PNP-SVC-CONTENT", "Written Content & Video Production", icon_video_play),
    ("PNP-SVC-MKTG8H", "General Marketing Support - 8h", icon_clock),
    ("PNP-ADDON-WORKSHOP", "Add-on Workshop", icon_easel),
    ("PNP-ADDON-EVENT", "Add-on Event", icon_calendar_star),
]


# ---------------------------------------------------------------------------
# Tile assembly
# ---------------------------------------------------------------------------
def paint_background(t: Tile):
    grid = 80
    ramp = Image.new("RGB", (grid, grid))
    px = ramp.load()
    for y in range(grid):
        for x in range(grid):
            k = (x / (grid - 1) * 0.35 + y / (grid - 1) * 0.65)
            px[x, y] = tuple(
                int(NAVY_DEEP[i] + (NAVY[i] - NAVY_DEEP[i]) * k) for i in range(3)
            )
    t.img.paste(ramp.resize(t.img.size, Image.BICUBIC), (0, 0))

    glow_res, peak, radius = 96, 46, 300
    mask = Image.new("L", (glow_res, glow_res))
    mpx = mask.load()
    for y in range(glow_res):
        for x in range(glow_res):
            dist = math.hypot(x / (glow_res - 1) - 0.5, y / (glow_res - 1) - 0.5) / 0.5
            mpx[x, y] = int(peak * max(0.0, 1 - dist) ** 2.2)

    span = int(2 * radius * SS)
    icon_cx, icon_cy = (ICON_BOX[0] + ICON_BOX[2]) / 2, (ICON_BOX[1] + ICON_BOX[3]) / 2
    t.img.paste(
        Image.new("RGB", (span, span), CYAN),
        (int((icon_cx - radius) * SS), int((icon_cy - radius) * SS)),
        mask.resize((span, span), Image.BICUBIC),
    )

    for i in range(SIZE):
        k = i / (SIZE - 1)
        col = tuple(int(CYAN[c] + (BLUE[c] - CYAN[c]) * k) for c in range(3))
        t.d.rectangle(t.box(i, SIZE - 10, i + 1, SIZE), fill=col)


def paint_header(t: Tile):
    play_mark(t, 48, 44, 46)
    t.text(120, 68, "PLUG AND PLAY", font(FONT_BLACK_CONDENSED, 27), WHITE, anchor="lm")
    t.stroke([(48, 118), (752, 118)], (255, 255, 255, 38), 3)


def wrap(draw, text, fnt, max_width):
    words, lines, cur = text.split(), [], ""
    for word in words:
        trial = f"{cur} {word}".strip()
        if draw.textlength(trial, font=fnt) <= max_width * SS or not cur:
            cur = trial
        else:
            lines.append(cur)
            cur = word
    lines.append(cur)
    return lines


def paint_caption(t: Tile, name: str, sku: str):
    label = name.upper()
    for size in (46, 42, 38, 34, 30, 27):
        fnt = font(FONT_BOLD, size)
        lines = wrap(t.d, label, fnt, 660)
        if len(lines) <= 3:
            break
    line_h = size * 1.18
    top = 610 - (len(lines) - 1) * line_h / 2
    for i, line in enumerate(lines):
        t.text(400, top + i * line_h, line, fnt, WHITE)
    t.stroke([(370, 700), (430, 700)], CYAN, 5)
    t.text(400, 738, sku, font(FONT_MEDIUM, 21), CYAN, spacing=2.5)


def build_tile(sku: str, name: str, icon) -> Image.Image:
    t = Tile()
    paint_background(t)
    paint_header(t)
    icon(t)
    paint_caption(t, name, sku)
    return t.finish()


def resource_name(sku: str) -> str:
    return "PnP_" + sku.removeprefix("PNP-").replace("-", "_")


def display_url(sku: str) -> str:
    return f"/resource/{resource_name(sku)}"


def write_static_resources(root: Path) -> list[Path]:
    outdir = root / STATIC_RESOURCE_DIR
    outdir.mkdir(parents=True, exist_ok=True)
    written = []
    for sku, name, icon in PRODUCTS:
        png = outdir / f"{resource_name(sku)}.png"
        build_tile(sku, name, icon).save(png, optimize=True)
        (outdir / f"{resource_name(sku)}.resource-meta.xml").write_text(
            RESOURCE_META.format(
                description=escape(
                    f"Plug & Play product tile for {name} ({sku}), used as Product2.DisplayUrl."
                )
            ),
            encoding="utf-8",
        )
        written.append(png)
        print(f"  {png.relative_to(root)}  ({png.stat().st_size // 1024} KB)")
    return written


def write_image_dataset(root: Path):
    """Write the Update-only Product2 plan that carries DisplayUrl."""
    path = root / IMAGE_DATASET_CSV
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle, quoting=csv.QUOTE_MINIMAL)
        writer.writerow(["DisplayUrl", "Name", "StockKeepingUnit"])
        for sku, name, _ in sorted(PRODUCTS, key=lambda product: product[0]):
            writer.writerow([display_url(sku), name, sku])
    print(f"  {path.relative_to(root)}  ({len(PRODUCTS)} rows)")


def patch_pcm_dataset(root: Path):
    """Keep the DisplayUrl column of the pnp-pcm plan in sync with the tiles."""
    path = root / PCM_DATASET_CSV
    if not path.exists():
        print(f"  skipped (not found): {PCM_DATASET_CSV}")
        return
    with path.open(newline="", encoding="utf-8") as handle:
        reader = csv.DictReader(handle)
        fieldnames = reader.fieldnames or []
        rows = list(reader)

    known = {sku for sku, _, _ in PRODUCTS}
    updated = 0
    for row in rows:
        sku = row.get("StockKeepingUnit", "")
        if sku in known and row.get("DisplayUrl") != display_url(sku):
            row["DisplayUrl"] = display_url(sku)
            updated += 1

    with path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames, quoting=csv.QUOTE_MINIMAL)
        writer.writeheader()
        writer.writerows(rows)
    print(f"  {path.relative_to(root)}  ({updated} DisplayUrl values updated)")


def contact_sheet(root: Path, dest: Path, cols=6, cell=260):
    rows = math.ceil(len(PRODUCTS) / cols)
    sheet = Image.new("RGB", (cols * cell, rows * cell), (8, 12, 34))
    for i, (sku, _, _) in enumerate(PRODUCTS):
        tile = Image.open(root / STATIC_RESOURCE_DIR / f"{resource_name(sku)}.png")
        sheet.paste(tile.resize((cell - 8, cell - 8), Image.LANCZOS), ((i % cols) * cell + 4, (i // cols) * cell + 4))
    sheet.save(dest)
    return dest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=Path(__file__).resolve().parents[2],
        help="Repository root (defaults to the checkout this script lives in)",
    )
    parser.add_argument("--sheet", type=Path, help="Also write a contact sheet to this path")
    args = parser.parse_args()

    print(f"Static resources -> {STATIC_RESOURCE_DIR}")
    write_static_resources(args.repo_root)
    print("Datasets:")
    write_image_dataset(args.repo_root)
    patch_pcm_dataset(args.repo_root)

    if args.sheet:
        print(f"Contact sheet -> {contact_sheet(args.repo_root, args.sheet)}")


if __name__ == "__main__":
    main()
