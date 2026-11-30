#!/usr/bin/env python3
"""Dev tool (M003): draws The Architects' first-pass logo and boot splash.

  - assets/graphics/branding/template_logo.png  (transparent, used in game;
    replaceable by custom/graphics/branding/logo.png)
  - assets/graphics/branding/splash.png         (boot splash on charcoal)

Barlow Condensed Bold, generous tracking, off-white; above it a thin sage
analog waveform: quiet noise that breaks into a short, regular keyed burst
(the signal) over the centre of the title; one evidence-red point marks it,
joined by a hairline to the crossbar of the first A (a hidden connection).
Usage: python3 tools/branding/make_logo.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
FONT = os.path.join(ROOT, "assets/fonts/barlow_condensed/BarlowCondensed-Bold.ttf")
FONT_M = os.path.join(ROOT, "assets/fonts/barlow_condensed/BarlowCondensed-Medium.ttf")
OUT = os.path.join(ROOT, "assets/graphics/branding")

CHARCOAL = (0x20, 0x25, 0x21)
SAGE = (0x89, 0x9C, 0x86)
OFFWHITE = (0xD9, 0xDC, 0xD1)
PAPER = (0xB3, 0xA5, 0x8F)
RED = (0x97, 0x57, 0x4C)

S = 3  # supersampling


def tracked(draw, xy, text, font, fill, tracking):
    x, y = xy
    for ch in text:
        draw.text((x, y), ch, font=font, fill=fill)
        x += draw.textlength(ch, font=font) + tracking
    return x


def text_width(draw, text, font, tracking):
    return sum(draw.textlength(ch, font=font) for ch in text) + tracking * (len(text) - 1)


def logo(width=2400, height=760):
    W, H = width * S, height * S
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    size = 300 * S
    font = ImageFont.truetype(FONT, size)
    track = int(size * 0.075)
    title = "THE ARCHITECTS"
    tw = text_width(d, title, font, track)
    x0 = (W - tw) / 2
    asc, desc = font.getmetrics()
    ty = H * 0.42
    tracked(d, (x0, ty), title, font, OFFWHITE + (255,), track)
    # the waveform, a hand's width above the capitals
    rnd = random.Random(1958)
    base = ty + asc * 0.1 - 70 * S
    pts = []
    n = 900
    burst_a, burst_b = 0.46, 0.62
    for i in range(n + 1):
        t = i / n
        x = x0 + t * tw
        quiet = (math.sin(t * 160) * 0.35 + math.sin(t * 410 + 1.3) * 0.25 + rnd.uniform(-0.5, 0.5) * 0.5) * 7 * S
        env = 1.0
        if burst_a < t < burst_b:
            u = (t - burst_a) / (burst_b - burst_a)
            key = 1.0 if int(u * 11) % 3 != 2 else 0.25
            env = math.sin(math.pi * u) ** 0.6 * key
            quiet += math.sin(t * 1400) * 46 * S * env
        fade = min(1.0, t * 12, (1 - t) * 12)
        pts.append((x, base + quiet * fade))
    d.line(pts, fill=SAGE + (255,), width=int(3.2 * S), joint="curve")
    # the marked point of the burst, and a hairline down to the first A
    peak_t = 0.555
    px = x0 + peak_t * tw
    py = base - 58 * S
    r = 9 * S
    d.ellipse((px - r, py - r, px + r, py + r), fill=RED + (255,))
    a_x = x0 + sum(d.textlength(ch, font=font) + track for ch in "THE ") + d.textlength("A", font=font) * 0.5
    bb = d.textbbox((0, ty), "A", font=font)
    a_y = bb[1] - 14 * S          # just above the apex of the first A
    steps = 60
    for i in range(steps):
        if i % 2:
            continue
        t0, t1 = i / steps, (i + 1) / steps
        d.line([(px + (a_x - px) * t0, py + (a_y - py) * t0), (px + (a_x - px) * t1, py + (a_y - py) * t1)],
               fill=RED + (200,), width=int(1.6 * S))
    rr = 5 * S
    d.ellipse((a_x - rr, a_y - rr, a_x + rr, a_y + rr), outline=RED + (255,), width=int(2 * S))
    # a thin rule under the title with a small frequency mark, old paper
    ry = ty + asc + desc * 0.2 + 40 * S
    d.line([(x0, ry), (x0 + tw, ry)], fill=PAPER + (110,), width=int(1.6 * S))
    small = ImageFont.truetype(FONT_M, 40 * S)
    cap = "RECEIVER  ·  1420.4 kHz  ·  SIGNAL INTERMITTENT"
    cw = text_width(d, cap, small, int(10 * S))
    tracked(d, ((W - cw) / 2, ry + 18 * S), cap, small, PAPER + (200,), int(10 * S))
    img = img.resize((width, height), Image.LANCZOS)
    bbox = img.getbbox()
    pad = 24
    img = img.crop((max(bbox[0] - pad, 0), max(bbox[1] - pad, 0), min(bbox[2] + pad, width), min(bbox[3] + pad, height)))
    return img


def splash(lg, w=1920, h=1080):
    bg = Image.new("RGBA", (w, h), CHARCOAL + (255,))
    # a soft vignette
    v = Image.new("L", (w, h), 0)
    dv = ImageDraw.Draw(v)
    dv.ellipse((-w * 0.2, -h * 0.4, w * 1.2, h * 1.4), fill=40)
    v = v.filter(ImageFilter.GaussianBlur(160))
    bg = Image.composite(Image.new("RGBA", (w, h), (0x2a, 0x30, 0x2b, 255)), bg, v)
    s = min(w * 0.62 / lg.width, 1.0)
    l2 = lg.resize((int(lg.width * s), int(lg.height * s)), Image.LANCZOS)
    bg.alpha_composite(l2, ((w - l2.width) // 2, (h - l2.height) // 2 - 20))
    return bg.convert("RGB")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    lg = logo()
    lg.save(os.path.join(OUT, "template_logo.png"))
    splash(lg).save(os.path.join(OUT, "splash.png"))
    print("wrote", lg.size)
